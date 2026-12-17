# Do not use `@importFrom renv` anywhere in this package: always call `renv::fn()`.
# Loading the renv namespace while the package is installed can drop the user's
# renv project library from `.libPaths()`, so later imports (e.g. stringr) are
# reported as missing and `remotes::install_github()` fails. See issue #181.

#' `packageCellar()` saves files from a renv.lock file into a cellar folder
#'
#' Saves the packages of a lockfile into a cellar that can be copied to a
#' Windows machine without internet access and restored there with
#' [installCellar()]. The cellar can be created on any operating system.
#'
#' CRAN packages are saved as Windows binaries, taken from the index built for
#' `targetR` (e.g. `bin/windows/contrib/4.4`), so no build tools are needed on
#' the target machine. Those versions can differ from `renv.lock`, so the
#' versions actually saved are written to `cellar.lock`, which
#' [installCellar()] restores from. Packages without a Windows binary for
#' `targetR` are saved as the exact lockfile version in source form (compiled
#' code then needs Rtools on the target). GitHub packages are saved as source at
#' the commit recorded in the lockfile.
#'
#' The cellar also gets a `bootstrap/` folder with studyGenerics and its
#' dependencies, and an `INSTALL.R` script that installs them with base R only,
#' so studyGenerics is available offline to run [installCellar()]. A
#' `cellar.json` file records the target.
#'
#' @param path Character string giving the cellar path. This must be supplied explicitly.
#' @param project Character string giving the project path. If omitted, defaults to `usethis::proj_get()`.
#' @param lockfile Character string giving the lockfile path. If omitted, defaults to `renv.lock` at the project base level provided by `usethis::proj_get()`.
#' @param type Character string specifying whether to download all packages (`"complete"`) or only packages from GitHub (`"github"`).
#' @param targetR R version (`"major.minor"`, e.g. `"4.4"`) of the Windows machine the cellar is for. If omitted, defaults to the current R version.
#' @param repos Character string giving the CRAN mirror to download from.
#' @returns Invisible
#'
#' @importFrom checkmate assertFileExists assertDirectoryExists assertChoice assertList
#' @importFrom usethis proj_get
#' @export
#'
#' @examples
#'
#' \dontrun{
#' # Every package in renv.lock, for Windows with the current R version
#' packageCellar(path = file.path(tempdir(), "cellar"))
#'
#' # For a Windows machine running R 4.4
#' packageCellar(
#'   path = file.path(tempdir(), "cellar"),
#'   targetR = "4.4"
#' )
#' }
packageCellar <- function(
  path,
  project,
  lockfile,
  type = "complete",
  targetR = NULL,
  repos = "https://cloud.r-project.org"
) {
  createCellar(
    path = path,
    project = project,
    lockfile = lockfile,
    type = type,
    targetOS = "windows",
    targetR = targetR,
    repos = repos
  )
}

# targetOS = "macos" is only used to test the offline flow on a Mac
createCellar <- function(
  path,
  project,
  lockfile,
  type = "complete",
  targetOS = "windows",
  targetR = NULL,
  repos = "https://cloud.r-project.org"
) {
  if (missing(project)) {
    project <- usethis::proj_get()
  }
  if (missing(lockfile)) {
    lockfile <- file.path(
      project,
      "renv.lock"
    )
  }
  if (missing(path)) {
    cli::cli_abort("{.arg path} must be supplied explicitly.")
  }
  if (!dir.exists(path)) {
    dir.create(
      path,
      recursive = TRUE
    )
  }
  checkmate::assertFileExists(lockfile)
  renv::lockfile_validate(lockfile = lockfile)
  checkmate::assertDirectoryExists(path)
  checkmate::assertChoice(type, c("complete", "github"))
  targetR <- targetR %||% currentTargetR()
  checkmate::assertChoice(targetOS, c("windows", "macos"))
  checkmate::assertString(targetR, pattern = "^[0-9]+\\.[0-9]+$")
  checkmate::assertString(repos)
  versions <- switch(
    type,
    complete = retrieveComplete(
      lockfile = lockfile,
      path = path,
      targetOS = targetOS,
      targetR = targetR,
      repos = repos
    ),
    github = retrieveGithub(
      lockfile = lockfile,
      path = path
    )
  )
  bootstrapCellar(
    path = path,
    targetOS = targetOS,
    targetR = targetR,
    repos = repos
  )
  writeCellarManifest(
    path = path,
    type = type,
    targetOS = targetOS,
    targetR = targetR,
    repos = repos,
    versions = if (is.data.frame(versions)) versions
  )
  return(invisible())
}

`%||%` <- function(x, y) if (is.null(x)) y else x

retrieveGithub <- function(
  lockfile,
  path
) {
  checkmate::assertDirectoryExists(path)
  checkmate::assertFileExists(lockfile)
  packageList(
    lockfile = lockfile,
    type = "github"
  ) |> 
    downloadGithub(
      path
  )
}

packageList <- function(
  lockfile,
  type = "github"
) {
  requireInstall("jsonvalidate")
  is_lockfile <- renv::lockfile_validate(
    lockfile = lockfile
  )
  if (isTRUE(is_lockfile)) {
    lockfile_data <- renv::lockfile_read(
      file = lockfile
    )
    cli::cli_alert_success(
      "{lockfile} read successfully"
    )
  } else {
    cli::cli_abort(
      "{lockfile} is not a valid renv.lock file"
    )
  }
  checkmate::assertChoice(
    type,
    c("github", "complete")
  )
  if (type == "github") {
    return(extractGithubList(lockfile_data$Packages))
  }
}

extractGithubList <- function(lockfile_data) {
  lockfile_data |> 
    lapply(
      FUN = function(x) {
        if (x$Source == "GitHub") {
          if (x$RemoteType == "github") {
            download_data <- list(
              Version = x$Version,
              RemoteRepo = x$RemoteRepo,
              RemoteUsername = x$RemoteUsername,
              RemoteHost = x$RemoteHost,
              RemoteSha = x$RemoteSha,
              Hash = x$Hash,
              Requirements = x$Requirements
            )
            return(download_data)
          }
        }
      }
    ) |> 
  Filter(
    Negate(is.null),
    x = _
  )
}

downloadGithub <- function(
  packageData,
  path
) {
  checkmate::assertList(packageData)
  checkmate::assertDirectoryExists(path)
  for (packageName in names(packageData)) {
    package <- packageData[[packageName]]
    if (is.null(package$RemoteSha)) {
      cli::cli_abort("No {.field RemoteSha} recorded for {.pkg {packageName}} in the lockfile.")
    }
    downloadGithubArchive(
      package = packageName,
      username = package$RemoteUsername,
      repo = package$RemoteRepo,
      sha = package$RemoteSha,
      destdir = path
    )
  }
  invisible(path)
}

# Saves the GitHub archive of one commit as <Package>_<sha>.tar.gz, the name
# renv::restore() looks for in the cellar. Only that package is downloaded.
downloadGithubArchive <- function(package, username, repo, sha, destdir) {
  destfile <- file.path(destdir, paste0(package, "_", sha, ".tar.gz"))
  token <- Sys.getenv("GITHUB_PAT", unset = Sys.getenv("GITHUB_TOKEN"))
  if (nzchar(token)) {
    url <- sprintf("https://api.github.com/repos/%s/%s/tarball/%s", username, repo, sha)
    headers <- c(Authorization = paste("token", token))
  } else {
    url <- sprintf("https://codeload.github.com/%s/%s/tar.gz/%s", username, repo, sha)
    headers <- NULL
  }
  status <- tryCatch(
    utils::download.file(url, destfile, mode = "wb", quiet = TRUE, headers = headers),
    error = function(e) 1L
  )
  if (!identical(as.integer(status), 0L)) {
    unlink(destfile)
    cli::cli_abort("Failed to download {.pkg {package}} ({username}/{repo}@{sha}) from GitHub.")
  }
  cli::cli_alert_success("Downloaded {.pkg {package}} from GitHub ({substr(sha, 1, 7)}).")
  invisible(destfile)
}

#' `installCellar()` installs files already saved in a cellar
#'
#' Restores the packages saved by [packageCellar()] without internet access.
#' On a machine without studyGenerics, first run `bootstrap/INSTALL.R` from the
#' cellar to install it.
#'
#' @param path Character string giving the cellar path. This must be supplied explicitly.
#' @param project Character string giving the project path. This must be supplied explicitly.
#' @param library Destination library. Defaults to the project's renv library.
#' @param lockfile Character string giving the lockfile path. If omitted, defaults to `cellar.lock` in the cellar when present (the versions saved by [packageCellar()]), otherwise `renv.lock` at the base level of `project`.
#'
#' @returns Invisible
#'
#' @importFrom checkmate assertFileExists assertDirectoryExists
#' @export
#'
#' @examples
#'
#' \dontrun{
#' project <- file.path(tempdir(), "project")
#' installCellar(
#'   path = file.path(tempdir(), "cellar"),
#'   project = project
#' )
#' }
installCellar <- function(
  path,
  project,
  library = renv::paths$library(project = project),
  lockfile
) {
  if (missing(project)) {
    cli::cli_abort("{.arg project} must be supplied explicitly.")
  }
  checkmate::assertDirectoryExists(project)
  if (missing(path)) {
    cli::cli_abort("{.arg path} must be supplied explicitly.")
  }
  checkmate::assertDirectoryExists(path)
  path <- normalizePath(path, winslash = "/")
  manifest <- checkCellarManifest(path)
  complete <- identical(manifest$type, "complete") ||
    (is.null(manifest) && file.exists(file.path(path, "cellar.lock")))
  if (complete) {
    # The default library can load renv, which checks repositories on startup
    # during R CMD check. Go offline before evaluating that argument.
    withr::local_options(list(
      repos = character(),
      renv.config.repos.override = character(),
      renv.config.install.remotes = FALSE,
      renv.config.pak.enabled = FALSE
    ))
  }
  if (!dir.exists(library)) {
    dir.create(library, recursive = TRUE)
  }
  library <- normalizePath(library)
  checkmate::assertDirectoryExists(library)
  if (missing(lockfile)) {
    lockfile <- file.path(path, "cellar.lock")
    if (complete) {
      cli::cli_alert_info("Restoring the versions saved in {.path {lockfile}}.")
    } else {
      lockfile <- file.path(
        project,
        "renv.lock"
      )
    }
  }
  checkmate::assertFileExists(lockfile)
  packages <- path |> 
    list.files()
  if (length(packages) == 0) {
    cli::cli_abort(
      glue::glue(
        "No packages found in cellar {path}"
      )
    )
  }
  cli::cli_alert_warning(
    "renv cache disabled during installation"
  )
  withr::local_envvar(
    c(
      RENV_CONFIG_CACHE_ENABLED = "FALSE",
      RENV_PATHS_CELLAR = normalizePath(path, winslash = "/"),
      RENV_PATHS_ROOT = library,
      RENV_PATHS_LIBRARY = library,
      RENV_PATHS_LIBRARY_ROOT = library,
      RENV_PATHS_LOCKFILE = lockfile
    )
  )
  if (complete) {
    installCompleteCellar(path, project, library, lockfile)
  } else {
    renv::restore(
      project = project, library = library, lockfile = lockfile,
      rebuild = TRUE, prompt = FALSE
    )
  }
  invisible(NULL)
}
