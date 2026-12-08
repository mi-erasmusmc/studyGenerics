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

test_that("a complete cellar verifies local archives in the default project library", {
  skip_on_cran()
  project <- withr::local_tempdir()
  cellar <- withr::local_tempdir()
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
    renv = list(Package = "renv", Version = renvVersion, Source = "Repository", Repository = "CRAN"),
    cellarfixture = list(Package = "cellarfixture", Version = "1.2.3", Source = "GitHub",
                         RemoteType = "github", RemoteRepo = "repo", RemoteUsername = "test",
                         RemoteSha = sha)
  ))
  file <- file.path(cellar, "cellar.lock")
  renv::lockfile_write(lock, file)
  installCellar(cellar, project)
  lib <- renv::paths$library(project = project)
  expect_identical(as.character(utils::packageVersion("renv", lib.loc = lib)), renvVersion)
  expect_identical(as.character(utils::packageVersion("cellarfixture", lib.loc = lib)), "1.2.3")
  expect_identical(utils::packageDescription("cellarfixture", lib.loc = lib, fields = "RemoteSha"), sha)

  # The archive is still 1.2.3. An installer exit status alone is insufficient.
  lock$Packages$cellarfixture$Version <- "1.2.4"
  renv::lockfile_write(lock, file)
  expect_error(installCellar(cellar, project), "verification failed for.*cellarfixture")
})
