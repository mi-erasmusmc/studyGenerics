# Helpers for packageCellar() / installCellar() -------------------------------
#
# Cellars target Windows machines. CRAN packages are taken from the binary
# index built for the target R version (e.g. bin/windows/contrib/4.4). That
# version may differ from the one in renv.lock ("approximate"), so the versions
# actually saved are written to `cellar.lock`, which installCellar() restores
# from. Packages missing from that index fall back to the exact lockfile
# version as source.
#
# The helpers also accept targetOS = "macos" (Apple silicon) so the full
# offline flow can be tested on a Mac; packageCellar() always uses "windows".

currentTargetOS <- function() {
  switch(
    Sys.info()[["sysname"]],
    Windows = "windows",
    Darwin = "macos",
    "other"
  )
}

currentTargetR <- function() {
  paste(
    R.version$major,
    strsplit(R.version$minor, ".", fixed = TRUE)[[1]][1],
    sep = "."
  )
}

# CRAN folder for Apple silicon binaries
macFlavor <- function(targetR) {
  if (package_version(targetR) >= "4.6") "sonoma-arm64" else "big-sur-arm64"
}

# Repository sub-directory holding binaries for the target
binaryContribPath <- function(targetOS, targetR) {
  switch(
    targetOS,
    windows = paste("bin", "windows", "contrib", targetR, sep = "/"),
    macos = paste("bin", "macosx", macFlavor(targetR), "contrib", targetR, sep = "/")
  )
}

# `type` for utils::install.packages() on the target machine
targetPkgType <- function(targetOS, targetR) {
  switch(
    targetOS,
    windows = "win.binary",
    macos = paste0("mac.binary.", macFlavor(targetR))
  )
}

# `type` for utils::download.packages() and tools::write_PACKAGES()
targetFileType <- function(targetOS) {
  switch(
    targetOS,
    windows = "win.binary",
    macos = "mac.binary"
  )
}

repositoryIndex <- function(repos, targetOS, targetR) {
  contribUrl <- paste(
    sub("/+$", "", repos),
    binaryContribPath(targetOS, targetR),
    sep = "/"
  )
  db <- suppressWarnings(
    utils::available.packages(
      contriburl = contribUrl,
      filters = "duplicates"
    )
  )
  if (nrow(db) == 0) {
    cli::cli_abort(
      c(
        "x" = "No package index found for {targetOS} / R {targetR}.",
        "i" = "Looked in {.url {contribUrl}}."
      )
    )
  }
  db
}

# A source directory with a DESCRIPTION alone is not an installed package.
cellarPackageDescription <- function(package, library, fields) {
  if (!file.exists(file.path(library, package, "Meta", "package.rds"))) {
    return(NULL)
  }
  tryCatch(
    utils::packageDescription(package, lib.loc = library, fields = fields, drop = FALSE),
    error = function(e) NULL
  )
}

corePackages <- function(packages, library = .Library) {
  core <- vapply(packages, function(package) {
    description <- cellarPackageDescription(package, library, "Priority")
    is.list(description) && description$Priority %in% c("base", "recommended")
  }, logical(1))
  packages[core]
}

dependencyClosure <- function(packages, db) {
  dependencies <- tools::package_dependencies(
    packages,
    db = db,
    which = c("Depends", "Imports", "LinkingTo"),
    recursive = TRUE
  )
  candidates <- setdiff(c(packages, unlist(dependencies, use.names = FALSE)), "R")
  setdiff(candidates, corePackages(candidates))
}

isCranRecord <- function(record) {
  if (!identical(record$Source, "Repository")) {
    return(FALSE)
  }
  repository <- record$Repository
  is.null(repository) ||
    toupper(repository) %in% c("CRAN", "RSPM", "PPM", "P3M") ||
    grepl(
      "cran|r-project\\.org|packagemanager\\.(posit|rstudio)\\.(co|com)/cran",
      repository,
      ignore.case = TRUE
    )
}

isGithubRecord <- function(record) {
  identical(record$Source, "GitHub") && identical(record$RemoteType, "github")
}

downloadIndexed <- function(packages, db, destdir, targetOS) {
  if (length(packages) == 0) {
    return(invisible(character()))
  }
  downloaded <- utils::download.packages(
    packages,
    destdir = destdir,
    available = db,
    contriburl = unique(db[, "Repository"]),
    type = targetFileType(targetOS),
    quiet = TRUE
  )
  failed <- setdiff(packages, downloaded[, 1])
  if (length(failed) > 0) {
    cli::cli_abort("Failed to download {.pkg {failed}}.")
  }
  # For file:// mirrors R returns the original archives without copying them.
  files <- downloaded[, 2]
  local <- normalizePath(dirname(files), winslash = "/") != normalizePath(destdir, winslash = "/")
  if (any(local) && !all(file.copy(files[local], destdir, overwrite = TRUE))) {
    cli::cli_abort("Could not copy the local mirror archives into {.path {destdir}}.")
  }
  invisible(file.path(destdir, basename(files)))
}

# Downloads the exact version as a source tarball (current CRAN or Archive)
downloadSourceExact <- function(package, version, repos, destdir) {
  file <- paste0(package, "_", version, ".tar.gz")
  base <- sub("/+$", "", repos)
  urls <- c(
    paste(base, "src", "contrib", file, sep = "/"),
    paste(base, "src", "contrib", "Archive", package, file, sep = "/")
  )
  destfile <- file.path(destdir, file)
  for (url in urls) {
    ok <- tryCatch(
      suppressWarnings(
        utils::download.file(url, destfile, mode = "wb", quiet = TRUE)
      ) == 0,
      error = function(e) FALSE
    )
    if (isTRUE(ok)) {
      return(TRUE)
    }
  }
  unlink(destfile)
  FALSE
}

retrieveBinaries <- function(records, path, targetOS, targetR, repos) {
  locked <- names(records)
  records <- Filter(isCranRecord, records)
  db <- repositoryIndex(repos, targetOS, targetR)
  lockVersions <- vapply(records, function(x) x$Version, character(1))
  packages <- names(records)
  indexed <- packages[packages %in% rownames(db)]
  notIndexed <- setdiff(packages, indexed)
  # dependencies of the approximate versions that are not in the lockfile
  cranIndex <- db[!rownames(db) %in% setdiff(locked, packages), , drop = FALSE]
  added <- setdiff(c("renv", dependencyClosure(indexed, cranIndex)), locked)
  unavailable <- setdiff(added, rownames(db))
  if (length(unavailable)) {
    cli::cli_abort("No {targetOS} binary or lockfile record for {.pkg {unavailable}}.")
  }
  nBinaries <- length(indexed) + length(added)
  cli::cli_alert_info(
    "Downloading {nBinaries} binar{?y/ies} for {targetOS} / R {targetR}."
  )
  downloadIndexed(c(indexed, added), db, path, targetOS)
  sourceOk <- vapply(
    notIndexed,
    function(package) {
      downloadSourceExact(package, lockVersions[[package]], repos, path)
    },
    logical(1)
  )
  indexedVersions <- unname(db[indexed, "Version"])
  result <- data.frame(
    Package = c(indexed, added, notIndexed),
    LockVersion = c(
      unname(lockVersions[indexed]),
      rep(NA_character_, length(added)),
      unname(lockVersions[notIndexed])
    ),
    CellarVersion = c(
      indexedVersions,
      unname(db[added, "Version"]),
      ifelse(sourceOk, unname(lockVersions[notIndexed]), NA_character_)
    ),
    Status = c(
      ifelse(indexedVersions == lockVersions[indexed], "exact", "approximate"),
      rep("added", length(added)),
      ifelse(sourceOk, "source", "failed")
    ),
    row.names = NULL
  )
  reportBinaries(result, targetOS, targetR)
  result
}

reportBinaries <- function(result, targetOS, targetR) {
  count <- function(status) sum(result$Status == status)
  cli::cli_alert_success(
    "{count('exact')} binar{?y/ies} match{?es/} renv.lock exactly."
  )
  approximate <- result[result$Status == "approximate", ]
  if (nrow(approximate) > 0) {
    changes <- paste0(
      approximate$Package, " ", approximate$LockVersion,
      " -> ", approximate$CellarVersion
    )
    cli::cli_alert_warning(
      "{nrow(approximate)} package{?s} use{?s/} the version built for {targetOS} / R {targetR} instead of renv.lock: {changes}."
    )
  }
  added <- result[result$Status == "added", ]
  if (nrow(added) > 0) {
    cli::cli_alert_info(
      "{nrow(added)} dependenc{?y/ies} of those versions added: {.pkg {added$Package}}."
    )
  }
  source <- result[result$Status == "source", ]
  if (nrow(source) > 0) {
    cli::cli_alert_warning(
      "{nrow(source)} package{?s} not built for {targetOS} / R {targetR}, saved as source (compiled code needs build tools on the target): {.pkg {source$Package}}."
    )
  }
  failed <- result[result$Status == "failed", ]
  if (nrow(failed) > 0) {
    cli::cli_abort(
      "Could not retrieve {.pkg {failed$Package}} as binary or source."
    )
  }
  invisible(result)
}

# Copy of the lockfile with the versions actually saved in the cellar
writeCellarLockfile <- function(lockfile, path, versions) {
  lock <- renv::lockfile_read(file = lockfile)
  changed <- versions[versions$Status %in% c("approximate", "added"), ]
  for (i in seq_len(nrow(changed))) {
    package <- changed$Package[[i]]
    version <- changed$CellarVersion[[i]]
    # The binary has its own dependencies and source metadata.
    lock$Packages[[package]] <- list(
      Package = package, Version = version, Source = "Repository", Repository = "CRAN"
    )
  }
  cellarLockfile <- file.path(path, "cellar.lock")
  renv::lockfile_write(lock, file = cellarLockfile)
  invisible(cellarLockfile)
}

retrieveComplete <- function(lockfile, path, targetOS, targetR, repos) {
  records <- renv::lockfile_read(file = lockfile)$Packages
  isCran <- vapply(records, isCranRecord, logical(1))
  isGithub <- vapply(records, isGithubRecord, logical(1))
  versions <- retrieveBinaries(records, path, targetOS, targetR, repos)
  if (any(isGithub)) {
    downloadGithub(extractGithubList(records[isGithub]), path)
  }
  other <- names(records)[!isCran & !isGithub]
  if (length(other) > 0) {
    cli::cli_alert_info(
      "Retrieving {length(other)} package{?s} from other sources as source: {.pkg {other}}."
    )
    withr::local_options(pkgType = "source")
    renv::retrieve(packages = other, lockfile = lockfile, destdir = path)
  }
  writeCellarLockfile(lockfile, path, versions)
  invisible(versions)
}

writeCellarManifest <- function(path, type, targetOS, targetR, repos, versions = NULL) {
  manifest <- list(
    createdBy = paste("studyGenerics", utils::packageVersion("studyGenerics")),
    created = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
    type = type,
    targetOS = targetOS,
    targetR = targetR,
    pkgType = targetPkgType(targetOS, targetR),
    repos = repos
  )
  if (!is.null(versions)) {
    manifest$approximated <- versions[versions$Status != "exact", , drop = FALSE]
    rownames(manifest$approximated) <- NULL
  }
  jsonlite::write_json(
    manifest,
    file.path(path, "cellar.json"),
    auto_unbox = TRUE,
    pretty = TRUE,
    dataframe = "rows"
  )
}

checkCellarManifest <- function(path) {
  manifestFile <- file.path(path, "cellar.json")
  if (!file.exists(manifestFile)) {
    return(invisible(NULL))
  }
  manifest <- jsonlite::read_json(manifestFile)
  if (!identical(manifest$type, "complete")) {
    return(invisible(manifest))
  }
  if (!identical(manifest$targetOS, currentTargetOS()) ||
      !identical(manifest$targetR, currentTargetR())) {
    cli::cli_abort(
      c(
        "x" = "This cellar was built for {manifest$targetOS} / R {manifest$targetR}, but this machine is {currentTargetOS()} / R {currentTargetR()}.",
        "i" = "Recreate it with {.code packageCellar(targetR = ...)}."
      )
    )
  }
  invisible(manifest)
}
