test_that("binary downloads use the selected mirror with no session mirror", {
  withr::local_options(repos = c(CRAN = "@CRAN@"))
  mirror <- withr::local_tempdir()
  cellar <- withr::local_tempdir()
  archive <- "cellarfixture_1.0.zip"
  writeLines("local mirror fixture", file.path(mirror, archive))
  url <- paste0("file:///", sub("^/", "", normalizePath(mirror, winslash = "/")))
  db <- cbind(Package = "cellarfixture", Version = "1.0",
              File = NA_character_, Repository = url)
  downloadIndexed("cellarfixture", db, cellar, "windows")
  expect_identical(readLines(file.path(cellar, archive)), "local mirror fixture")
  downloadIndexed("cellarfixture", db, mirror, "windows")
  expect_identical(readLines(file.path(mirror, archive)), "local mirror fixture")
})

test_that("Windows R 4.4 selects the 4.4 build of rlang (#35)", {
  mirror <- withr::local_tempdir()
  cellar <- withr::local_tempdir()
  repo <- paste0("file:///", sub("^/", "", normalizePath(mirror, winslash = "/")))

  # Same package versions and filenames, with the R release as a marker.
  for (r in c("4.4", "4.6")) {
    path <- file.path(mirror, "bin/windows/contrib", r)
    dir.create(path, recursive = TRUE)
    writeLines(c(
      "Package: rlang", "Version: 1.2.0", "",
      "Package: renv", "Version: 1.0.11"
    ), file.path(path, "PACKAGES"))
    writeLines(r, file.path(path, "rlang_1.2.0.zip"))
    writeLines(r, file.path(path, "renv_1.0.11.zip"))
  }

  records <- list(rlang = list(
    Package = "rlang", Version = "1.2.0", Source = "Repository", Repository = "CRAN"
  ))
  retrieveBinaries(records, cellar, "windows", "4.4", repo)

  expect_identical(readLines(file.path(cellar, "rlang_1.2.0.zip")), "4.4")
})

test_that("a CRAN dependency cannot replace a GitHub record and renv is bundled", {
  cellar <- withr::local_tempdir()
  lock <- file.path(cellar, "renv.lock")
  records <- list(
    lifecycle = list(Package = "lifecycle", Version = "1.0.4", Source = "Repository", Repository = "CRAN"),
    rlang = list(Package = "rlang", Version = "1.1.4", Source = "GitHub", RemoteType = "github",
                 RemoteRepo = "rlang", RemoteUsername = "r-lib", RemoteSha = strrep("a", 40))
  )
  records$lifecycle$RemoteType <- "standard"
  records$lifecycle$RemoteSha <- "1.0.4"
  renv::lockfile_write(list(Packages = records), lock)
  pkgs <- c("lifecycle", "rlang", "renv")
  db <- cbind(Package = pkgs, Version = c("1.0.5", "1.1.7", "1.1.8"),
              Depends = NA_character_, Imports = c("rlang", NA, NA), LinkingTo = NA_character_)
  rownames(db) <- pkgs
  binaries <- character()
  local_mocked_bindings(
    repositoryIndex = function(...) db,
    downloadIndexed = function(packages, ...) binaries <<- packages,
    downloadGithub = function(...) NULL
  )
  retrieveComplete(lock, cellar, "windows", "4.4", "https://example.invalid")
  saved <- renv::lockfile_read(file.path(cellar, "cellar.lock"))$Packages
  expect_setequal(binaries, c("lifecycle", "renv"))
  expect_identical(saved$rlang, records$rlang)
  expect_identical(saved$renv$Version, "1.1.8")
  expect_null(saved$lifecycle$RemoteSha)
})

test_that("missing archives fail before a complete restore can go online", {
  project <- withr::local_tempdir()
  cellar <- withr::local_tempdir()
  records <- list(renv = list(Package = "renv", Version = "0.0.1",
                              Source = "Repository", Repository = "CRAN"))
  renv::lockfile_write(list(Packages = records), file.path(cellar, "cellar.lock"))
  expect_error(installCellar(cellar, project), "renv.*0.0.1")
})

test_that("verification checks the target library, version and GitHub SHA", {
  lib <- withr::local_tempdir()
  withrRecord <- list(Package = "withr", Version = as.character(utils::packageVersion("withr")),
                      Source = "Repository", Repository = "CRAN")
  expect_identical(cellarMismatches(list(withr = withrRecord), lib), "withr")
  meta <- file.path(lib, "cellarfixture", "Meta")
  dir.create(meta, recursive = TRUE)
  metadata <- readRDS(system.file("Meta", "package.rds", package = "withr"))
  metadata$DESCRIPTION[c("Package", "Version", "RemoteSha")] <- c("cellarfixture", "1.0", "old")
  saveRDS(metadata, file.path(meta, "package.rds"))
  record <- list(Package = "cellarfixture", Version = "1.0", Source = "GitHub", RemoteSha = "new")
  expect_identical(cellarMismatches(list(cellarfixture = record), lib), "cellarfixture")
  record$RemoteSha <- "old"
  expect_length(cellarMismatches(list(cellarfixture = record), lib), 0)
  record$Version <- "2.0"
  expect_identical(cellarMismatches(list(cellarfixture = record), lib), "cellarfixture")
})

test_that("a complete cellar verifies local archives without querying repositories (#206)", {
  skip_on_cran()
  project <- withr::local_tempdir()
  cellar <- withr::local_tempdir(pattern = "offline cellar ")
  withr::local_envvar(c(RENV_PATHS_LIBRARY_ROOT = withr::local_tempdir(),
                        RENV_PATHS_ROOT = withr::local_tempdir()))
  renvVersion <- as.character(utils::packageVersion("renv"))
  expect_true(downloadSourceExact("renv", renvVersion, "https://cloud.r-project.org", cellar))
  withr::local_envvar(c(http_proxy = "http://127.0.0.1:1", https_proxy = "http://127.0.0.1:1"))

  # Simulate a GitHub archive. The package DESCRIPTION has no RemoteSha.
  source <- withr::local_tempdir()
  pkg <- file.path(source, "repo-commit")
  dir.create(pkg)
  writeLines(c("Package: cellarfixture", "Version: 1.2.3", "Title: Cellar Fixture",
               "Description: Offline test fixture.", "License: CC0", "Author: Test Author",
               "Maintainer: Test Author <test@example.org>"), file.path(pkg, "DESCRIPTION"))
  file.create(file.path(pkg, "NAMESPACE"))
  sha <- strrep("a", 40)
  withr::with_dir(source, utils::tar(file.path(cellar, paste0("cellarfixture_", sha, ".tar.gz")),
                                    "repo-commit", compression = "gzip", tar = "internal"))
  lock <- list(Packages = list(
    renv = list(Package = "renv", Version = renvVersion, Source = "Repository",
                Repository = "https://packagemanager.posit.co/cran/latest"),
    cellarfixture = list(Package = "cellarfixture", Version = "1.2.3", Source = "GitHub",
                         RemoteType = "github", RemoteRepo = "repo", RemoteUsername = "test",
                         RemoteSha = sha)
  ))
  file <- file.path(cellar, "cellar.lock")
  renv::lockfile_write(lock, file)

  # Failed index requests can be non-fatal, so count the attempts directly.
  queries <- character()
  local_mocked_bindings(
    renv_available_packages_query = function(type, repos, ...) {
      queries <<- c(queries, repos)
      list()
    },
    .package = "renv"
  )
  before <- options("repos", "renv.config.repos.override")
  installCellar(cellar, project)
  expect_identical(options("repos", "renv.config.repos.override"), before)
  expect_no_error(installCellar(cellar, project))
  expect_length(queries, 0L)
  lib <- renv::paths$library(project = project)
  expect_identical(as.character(utils::packageVersion("renv", lib.loc = lib)), renvVersion)
  expect_identical(as.character(utils::packageVersion("cellarfixture", lib.loc = lib)), "1.2.3")
  expect_identical(utils::packageDescription("cellarfixture", lib.loc = lib, fields = "RemoteSha"), sha)

  # The archive is still 1.2.3. An installer exit status alone is insufficient.
  lock$Packages$cellarfixture$Version <- "1.2.4"
  renv::lockfile_write(lock, file)
  expect_error(installCellar(cellar, project), "verification failed for.*cellarfixture")
})

test_that("a restored Windows R 4.4 library loads SqlRender (#35)", {
  skip_on_cran()
  skip_if_not(currentTargetOS() == "windows" && currentTargetR() == "4.4")

  project <- withr::local_tempdir()
  cellar <- withr::local_tempdir()
  lib <- file.path(project, "library")

  # Versions from the obesity study v1.5.0 lockfile.
  records <- list(
    SqlRender = list(Package = "SqlRender", Version = "1.19.5", Source = "Repository", Repository = "CRAN"),
    rlang = list(Package = "rlang", Version = "1.2.0", Source = "Repository", Repository = "CRAN")
  )
  renv::lockfile_write(list(
    R = list(Version = "4.4.1", Repositories = c(CRAN = "https://cloud.r-project.org")),
    Packages = records
  ), file.path(project, "renv.lock"))

  packageCellar(path = cellar, project = project, targetR = "4.4")
  for (pkg in names(records)) {
    archive <- paste0(pkg, "_", records[[pkg]]$Version, ".zip")
    zip <- file.path(cellar, archive)
    expect_true(file.exists(zip), info = archive)
    desc <- unz(zip, paste0(pkg, "/DESCRIPTION"))
    expect_match(read.dcf(desc, "Built")[1, 1], "^R 4[.]4[.]", info = archive)
  }

  withr::local_envvar(
    http_proxy = "http://127.0.0.1:1", https_proxy = "http://127.0.0.1:1"
  )
  installCellar(path = cellar, project = project, library = lib)

  # Start fresh so testthat's loaded rlang cannot mask a broken project DLL.
  check <- quote({
    args <- commandArgs(trailingOnly = TRUE)
    lib <- args[[1L]]
    package <- args[[2L]]
    .libPaths(lib, include.site = FALSE)
    stopifnot(!"rlang" %in% loadedNamespaces())
    library(package, lib.loc = lib, character.only = TRUE)
    dll <- getLoadedDLLs()[["rlang"]][["path"]]
    expected <- file.path(lib, "rlang", "libs", "x64", "rlang.dll")
    stopifnot(identical(
      normalizePath(dll, mustWork = TRUE),
      normalizePath(expected, mustWork = TRUE)
    ))
  })
  status <- system2(
    file.path(R.home("bin"), "Rscript.exe"),
    args = c("--vanilla", "-", shQuote(lib), records$SqlRender$Package),
    input = deparse(check)
  )
  expect_equal(status, 0L)
})
