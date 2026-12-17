# Install complete cellars from explicit local archives so packages visible in
# the tools or system library cannot satisfy the project-library check.
installCompleteCellar <- function(path, project, library, lockfile) {
  records <- renv::lockfile_read(lockfile)$Packages
  binary <- switch(currentTargetOS(), windows = ".zip", macos = ".tgz", NULL)

  bootstrapRenv <- character()
  # Earlier complete cellars sometimes supplied renv only in bootstrap/.
  if (is.null(records$renv)) {
    bootstrapDir <- file.path(path, "bootstrap", binaryContribPath(currentTargetOS(), currentTargetR()))
    bootstrapRenv <- list.files(bootstrapDir, pattern = "^renv_[0-9.]+\\.(zip|tgz)$", full.names = TRUE)
    if (length(bootstrapRenv) != 1L) {
      cli::cli_abort("Missing renv in {.file {lockfile}} and in the bootstrap. Rebuild the cellar.")
    }
    version <- sub("^renv_(.*)\\.(zip|tgz)$", "\\1", basename(bootstrapRenv))
    records$renv <- list(Package = "renv", Version = version, Source = "Repository",
                         Repository = "CRAN")
  }

  needed <- cellarMismatches(records, library)
  if (length(needed)) {
    # Resolve dependencies from the archives. Keep the lock records for verification.
    installRecords <- records
    for (name in names(records)) {
      record <- records[[name]]
      id <- if (isCranRecord(record)) record$Version else record$RemoteSha %||% record$Version
      stem <- paste0(name, "_", id)
      files <- paste0(stem, c(binary, ".tar.gz"))
      candidates <- c(file.path(path, files), file.path(path, name, files))
      if (name == "renv") {
        candidates <- c(candidates, bootstrapRenv)
      }
      found <- candidates[file.exists(candidates)]
      if (!length(found)) {
        cli::cli_abort("Missing archive for {.pkg {name}} {record$Version} in {.path {path}}.")
      }
      installRecords[[name]]$Path <- found[[1L]]
      installRecords[[name]]$Source <- "Local"
      # renv needs a printable reference for local archives with GitHub metadata.
      if (isGithubRecord(record) && is.null(record$RemotePkgRef)) {
        installRecords[[name]]$RemotePkgRef <- paste0(
          record$RemoteUsername, "/", record$RemoteRepo, "@", record$RemoteSha
        )
      }
    }

    withr::local_options(list(
      repos = character(),
      renv.config.repos.override = character(),
      renv.config.install.remotes = FALSE,
      renv.config.pak.enabled = FALSE
    ))
    renv::install(
      packages = unname(installRecords), library = library, project = project,
      rebuild = needed, prompt = FALSE, transactional = TRUE
    )
  }

  mismatches <- cellarMismatches(records, library)
  if (length(mismatches)) {
    cli::cli_abort("Project library verification failed for {.pkg {mismatches}}. Check {.file {lockfile}}.")
  }
  cli::cli_alert_success("Verified {length(records)} package{?s} in {.path {library}}.")
  invisible(NULL)
}

cellarMismatches <- function(records, library) {
  matches <- vapply(records, function(record) {
    installed <- cellarPackageDescription(record$Package, library, c("Version", "RemoteSha"))
    is.list(installed) &&
      identical(installed$Version, record$Version) &&
      (isCranRecord(record) || is.null(record$RemoteSha) ||
         identical(installed$RemoteSha, record$RemoteSha))
  }, logical(1))
  names(records)[!matches]
}
