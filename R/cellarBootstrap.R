# Bootstrap folder inside the cellar ------------------------------------------
#
# `<cellar>/bootstrap/` is a small local package repository holding
# studyGenerics (built as a source package, it has no compiled code) and its
# dependencies as binaries for the target, plus an INSTALL.R script. On a machine
# without internet access, base R installs studyGenerics from it into a
# separate library, and studyGenerics::installCellar() then restores the study.

bootstrapCellar <- function(path, targetOS, targetR, repos) {
  bootstrapDir <- file.path(path, "bootstrap")
  unlink(bootstrapDir, recursive = TRUE)
  sourceDir <- file.path(bootstrapDir, "src", "contrib")
  dir.create(sourceDir, recursive = TRUE)
  tarball <- buildStudyGenerics(sourceDir, repos)
  description <- readTarballDescription(tarball)
  db <- repositoryIndex(repos, targetOS, targetR)
  dependencies <- dependencyClosure(descriptionDependencies(description), db)
  missing <- setdiff(dependencies, rownames(db))
  if (length(missing) > 0) {
    cli::cli_abort(
      "Dependencies of studyGenerics not available for {targetOS} / R {targetR}: {.pkg {missing}}."
    )
  }
  packageDir <- file.path(bootstrapDir, binaryContribPath(targetOS, targetR))
  dir.create(packageDir, recursive = TRUE, showWarnings = FALSE)
  downloadIndexed(dependencies, db, packageDir, targetOS)
  tools::write_PACKAGES(sourceDir, type = "source")
  # These binaries come from the target repository and already have index records.
  index <- db[dependencies, setdiff(colnames(db), c("Repository", "Path")), drop = FALSE]
  write.dcf(index, file.path(packageDir, "PACKAGES"))
  compressed <- gzfile(file.path(packageDir, "PACKAGES.gz"), "wt")
  tryCatch(write.dcf(index, compressed), finally = close(compressed))
  saveRDS(index, file.path(packageDir, "PACKAGES.rds"), compress = "xz")
  writeBootstrapScript(bootstrapDir, targetOS, targetR, dependencies)
  cli::cli_alert_success(
    "Bootstrap for studyGenerics {description$Version} ({length(dependencies)} dependencies) saved in {.path {bootstrapDir}}."
  )
  invisible(bootstrapDir)
}

# Builds the running studyGenerics as a clean source package in `destdir`
buildStudyGenerics <- function(destdir, repos) {
  sourcePath <- studyGenericsSource(repos)
  rBinary <- file.path(
    R.home("bin"),
    if (.Platform$OS.type == "windows") "R.exe" else "R"
  )
  output <- withr::with_dir(
    destdir,
    suppressWarnings(
      system2(
        rBinary,
        c("CMD", "build", "--no-build-vignettes", "--no-manual", shQuote(sourcePath)),
        stdout = TRUE,
        stderr = TRUE
      )
    )
  )
  tarball <- list.files(
    destdir,
    pattern = "^studyGenerics_.*\\.tar\\.gz$",
    full.names = TRUE
  )
  status <- attr(output, "status")
  if ((!is.null(status) && status != 0) || length(tarball) != 1) {
    buildLog <- paste(utils::tail(output, 20), collapse = "\n")
    cli::cli_abort(
      c(
        "x" = "R CMD build failed for studyGenerics.",
        "i" = "{buildLog}"
      )
    )
  }
  tarball
}

isSourcePackage <- function(path) {
  file.exists(file.path(path, "DESCRIPTION")) &&
    dir.exists(file.path(path, "R")) &&
    !file.exists(file.path(path, "R", "studyGenerics.rdb"))
}

# Directory with the source of the running studyGenerics
studyGenericsSource <- function(repos) {
  checkout <- Sys.getenv("STUDYGENERICS_SOURCE")
  if (nzchar(checkout)) {
    version <- as.character(getNamespaceVersion("studyGenerics"))
    if (isSourcePackage(checkout)) {
      description <- read.dcf(file.path(checkout, "DESCRIPTION"), fields = c("Package", "Version"))
      if (identical(as.vector(description), c("studyGenerics", version))) {
        return(normalizePath(checkout, winslash = "/"))
      }
    }
    cli::cli_abort("{.envvar STUDYGENERICS_SOURCE} must point to a source checkout of studyGenerics {version}.")
  }
  namespacePath <- getNamespaceInfo("studyGenerics", "path")
  if (isSourcePackage(namespacePath)) {
    # loaded with pkgload / devtools from a source checkout
    return(namespacePath)
  }
  description <- utils::packageDescription("studyGenerics")
  downloadDir <- tempfile("studyGenerics-source")
  dir.create(downloadDir)
  if (identical(description$RemoteType, "github") && !is.null(description$RemoteSha)) {
    archive <- downloadGithubArchive(
      package = "studyGenerics",
      username = description$RemoteUsername,
      repo = description$RemoteRepo,
      sha = description$RemoteSha,
      destdir = downloadDir
    )
  } else if (!is.null(description$Repository)) {
    found <- downloadSourceExact("studyGenerics", description$Version, repos, downloadDir)
    if (!found) {
      cli::cli_abort(
        "studyGenerics {description$Version} not found in {.url {repos}}."
      )
    }
    archive <- file.path(downloadDir, paste0("studyGenerics_", description$Version, ".tar.gz"))
  } else {
    cli::cli_abort(
      c(
        "x" = "Cannot tell where the installed studyGenerics came from.",
        "i" = "Install it from GitHub (e.g. {.code renv::install(\"mi-erasmusmc/studyGenerics\")}) or CRAN."
      )
    )
  }
  extractDir <- file.path(downloadDir, "source")
  utils::untar(archive, exdir = extractDir)
  topDir <- list.dirs(extractDir, recursive = FALSE)
  if (length(topDir) != 1) {
    cli::cli_abort("Unexpected layout in {.path {archive}}.")
  }
  topDir
}

readTarballDescription <- function(tarball) {
  extractDir <- withr::local_tempdir()
  package <- sub("_.*$", "", basename(tarball))
  utils::untar(
    tarball,
    files = paste(package, "DESCRIPTION", sep = "/"),
    exdir = extractDir
  )
  as.list(read.dcf(file.path(extractDir, package, "DESCRIPTION"))[1, ])
}

descriptionDependencies <- function(description) {
  fields <- unlist(
    description[intersect(c("Depends", "Imports", "LinkingTo"), names(description))],
    use.names = FALSE
  )
  packages <- trimws(gsub("\\([^)]*\\)", "", unlist(strsplit(fields, ","))))
  setdiff(packages[nzchar(packages)], "R")
}

writeBootstrapScript <- function(bootstrapDir, targetOS, targetR, dependencies) {
  dependencyLines <- paste0(
    "c(\n",
    paste0("    \"", dependencies, "\"", collapse = ",\n"),
    "\n  )"
  )
  script <- bootstrapTemplate
  replacements <- c(
    "{{DATE}}" = format(Sys.Date()),
    "{{OS}}" = targetOS,
    "{{R}}" = targetR,
    "{{TYPE}}" = targetPkgType(targetOS, targetR),
    "{{CONTRIB}}" = binaryContribPath(targetOS, targetR),
    "{{DEPENDENCIES}}" = dependencyLines
  )
  for (key in names(replacements)) {
    script <- gsub(key, replacements[[key]], script, fixed = TRUE)
  }
  scriptFile <- file.path(bootstrapDir, "INSTALL.R")
  writeLines(script, scriptFile)
  invisible(scriptFile)
}

bootstrapTemplate <- '# studyGenerics offline bootstrap -----------------------------------------------
# Generated by studyGenerics::packageCellar() on {{DATE}}.
# Target: {{OS}}, R {{R}}.
#
# Installs studyGenerics and its dependencies from this folder, without internet
# access, into a separate library so the study library is not affected.
#
# From a terminal (recommended, outside any renv project):
#   Rscript --vanilla path/to/cellar/bootstrap/INSTALL.R [library]
#
# Or from R:
#   studyGenericsLibrary <- "path/to/library"   # optional
#   source("path/to/cellar/bootstrap/INSTALL.R")
#
# The library defaults to a "studyGenerics-library" folder next to the cellar.

local({
  targetOS <- "{{OS}}"
  targetR <- "{{R}}"
  pkgType <- "{{TYPE}}"
  dependencies <- {{DEPENDENCIES}}

  # Locate this script (source() first, then Rscript)
  scriptFile <- NULL
  viaRscript <- FALSE
  for (i in rev(seq_len(sys.nframe()))) {
    ofile <- sys.frame(i)$ofile
    if (!is.null(ofile)) {
      scriptFile <- ofile
      break
    }
  }
  if (is.null(scriptFile)) {
    fileArg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
    if (length(fileArg) > 0) {
      # Rscript encodes spaces in the script path as "~+~"
      scriptFile <- gsub("~+~", " ", sub("^--file=", "", fileArg[[1]]), fixed = TRUE)
      viaRscript <- TRUE
    }
  }
  if (is.null(scriptFile)) {
    stop("Run this script with Rscript or source() so its location is known.", call. = FALSE)
  }
  bootstrapDir <- normalizePath(dirname(scriptFile), winslash = "/")
  cellarDir <- dirname(bootstrapDir)

  # Check the platform matches the binaries
  runningOS <- switch(Sys.info()[["sysname"]], Windows = "windows", Darwin = "macos", "other")
  runningR <- paste(R.version$major, strsplit(R.version$minor, ".", fixed = TRUE)[[1]][1], sep = ".")
  if (runningOS != targetOS || runningR != targetR) {
    stop(
      sprintf(
        "This bootstrap holds binaries for %s / R %s, but this machine is %s / R %s.",
        targetOS, targetR, runningOS, runningR
      ),
      call. = FALSE
    )
  }

  # Library to install into
  args <- if (viaRscript) commandArgs(trailingOnly = TRUE) else character()
  lib <- if (exists("studyGenericsLibrary", envir = globalenv())) {
    get("studyGenericsLibrary", envir = globalenv())
  } else if (length(args) > 0) {
    args[[1]]
  } else {
    file.path(dirname(cellarDir), "studyGenerics-library")
  }
  dir.create(lib, recursive = TRUE, showWarnings = FALSE)
  lib <- normalizePath(lib, winslash = "/")
  .libPaths(c(lib, .libPaths()))

  # Install from the files directly (repos = NULL): no repository is contacted
  binaryFiles <- list.files(
    file.path(bootstrapDir, "{{CONTRIB}}"),
    pattern = "\\\\.(zip|tgz)$",
    full.names = TRUE
  )
  missing <- setdiff(dependencies, sub("_.*$", "", basename(binaryFiles)))
  if (length(missing) > 0) {
    stop("Missing from the bootstrap folder: ", paste(missing, collapse = ", "), call. = FALSE)
  }
  sourceFile <- list.files(
    file.path(bootstrapDir, "src", "contrib"),
    pattern = "^studyGenerics_.*\\\\.tar\\\\.gz$",
    full.names = TRUE
  )
  # dependencies as binaries, then studyGenerics (no compiled code) from source
  utils::install.packages(binaryFiles, lib = lib, repos = NULL, type = pkgType)
  utils::install.packages(sourceFile, lib = lib, repos = NULL, type = "source")
  if (!requireNamespace("studyGenerics", lib.loc = lib, quietly = TRUE)) {
    stop("studyGenerics could not be installed in ", lib, call. = FALSE)
  }
  message(
    "\\nstudyGenerics installed in ", lib, "\\n\\n",
    "For a complete cellar, start R --vanilla outside the study.\\n",
    "Set project to the folder containing the study renv.lock, then run:\\n",
    "  .libPaths(c(\\"", lib, "\\", .libPaths()))\\n",
    "  project <- \\"path/to/study\\"\\n",
    "  cellar <- \\"", cellarDir, "\\"\\n",
    "  studyGenerics::installCellar(path = cellar, project = project)\\n",
    "After verification, close R and open the study project.\\n",
    "Skip the online dependency setup in the study instructions.\\n"
  )
})
'
