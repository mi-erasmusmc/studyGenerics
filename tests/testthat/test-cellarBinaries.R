test_that("target paths and package types", {
  expect_equal(binaryContribPath("windows", "4.4"), "bin/windows/contrib/4.4")
  expect_equal(binaryContribPath("macos", "4.4"), "bin/macosx/big-sur-arm64/contrib/4.4")
  expect_equal(binaryContribPath("macos", "4.6"), "bin/macosx/sonoma-arm64/contrib/4.6")
  expect_equal(targetPkgType("windows", "4.4"), "win.binary")
  expect_equal(targetPkgType("macos", "4.6"), "mac.binary.sonoma-arm64")
  expect_equal(targetFileType("macos"), "mac.binary")
  expect_match(currentTargetR(), "^[0-9]+\\.[0-9]+$")
})

test_that("lockfile records are classified by source", {
  expect_true(isCranRecord(list(Source = "Repository", Repository = "CRAN")))
  expect_true(isCranRecord(list(Source = "Repository", Repository = "RSPM")))
  expect_true(isCranRecord(list(Source = "Repository", Repository = "https://cloud.r-project.org")))
  expect_true(isCranRecord(list(Source = "Repository", Repository = "https://packagemanager.posit.co/cran/latest")))
  expect_false(isCranRecord(list(Source = "Repository", Repository = "https://ohdsi.r-universe.dev")))
  expect_false(isCranRecord(list(Source = "Bioconductor")))
  expect_true(isGithubRecord(list(Source = "GitHub", RemoteType = "github")))
  expect_false(isGithubRecord(list(Source = "Repository", Repository = "CRAN")))
})

test_that("descriptionDependencies drops versions and R", {
  description <- list(
    Depends = "R (>= 4.2.0)",
    Imports = "cli,\n    renv (>= 1.0.0),\n    glue",
    LinkingTo = "cpp11"
  )
  expect_equal(descriptionDependencies(description), c("cli", "renv", "glue", "cpp11"))
})

test_that("only base and recommended dependency candidates are core packages", {
  library <- withr::local_tempdir()
  priorities <- c(basepkg = "base", recpkg = "recommended", ordinary = NA, unrelated = "base")
  for (pkg in names(priorities)) {
    meta <- file.path(library, pkg, "Meta")
    dir.create(meta, recursive = TRUE)
    description <- c(Package = pkg, Version = "1.0", Priority = priorities[[pkg]])
    saveRDS(list(DESCRIPTION = description), file.path(meta, "package.rds"))
  }

  candidates <- c("basepkg", "recpkg", "ordinary", "missingpkg")
  expect_identical(corePackages(candidates, library), c("basepkg", "recpkg"))
})

test_that("writeCellarLockfile records the versions saved in the cellar", {
  path <- withr::local_tempdir()
  lockfile <- testthat::test_path("data", "renv.lock")
  versions <- data.frame(
    Package = c("DBI", "newDependency", "dplyr"),
    LockVersion = c("1.2.3", NA, "1.1.4"),
    CellarVersion = c("9.9.9", "0.1.0", "1.1.4"),
    Status = c("approximate", "added", "exact")
  )
  original <- renv::lockfile_read(lockfile)
  cellarLock <- writeCellarLockfile(lockfile, path, versions) |>
    renv::lockfile_read()
  expect_equal(cellarLock$Packages$DBI$Version, "9.9.9")
  expect_null(cellarLock$Packages$DBI$Hash)
  expect_equal(cellarLock$Packages$newDependency$Version, "0.1.0")
  expect_equal(cellarLock$Packages$dplyr, original$Packages$dplyr)
  expect_equal(
    cellarLock$Packages$DarwinShinyModules$RemoteSha,
    original$Packages$DarwinShinyModules$RemoteSha
  )
})

test_that("checkCellarManifest stops on a different platform", {
  path <- withr::local_tempdir()
  expect_null(checkCellarManifest(path))
  otherOS <- if (currentTargetOS() == "windows") "macos" else "windows"
  jsonlite::write_json(
    list(type = "complete", targetOS = otherOS, targetR = currentTargetR()),
    file.path(path, "cellar.json"),
    auto_unbox = TRUE
  )
  expect_error(checkCellarManifest(path), "was built for")
  # GitHub-only cellars hold source packages
  jsonlite::write_json(
    list(type = "github", targetOS = otherOS, targetR = currentTargetR()),
    file.path(path, "cellar.json"),
    auto_unbox = TRUE
  )
  expect_no_error(checkCellarManifest(path))
})

test_that("installCellar refuses a cellar built for another platform", {
  path <- withr::local_tempdir()
  project <- withr::local_tempdir()
  file.copy(testthat::test_path("data", "renv.lock"), project)
  writeLines("x", file.path(path, "dummy_1.0.tar.gz"))
  jsonlite::write_json(
    list(type = "complete", targetOS = "windows", targetR = "1.0"),
    file.path(path, "cellar.json"),
    auto_unbox = TRUE
  )
  expect_error(
    installCellar(
      path = path,
      project = project,
      library = file.path(project, "library")
    ),
    "was built for"
  )
})

test_that("bootstrap script is valid R and lists the dependencies", {
  path <- withr::local_tempdir()
  script <- writeBootstrapScript(path, "windows", "4.4", c("cli", "renv"))
  expect_no_error(parse(script))
  content <- readLines(script)
  expect_true(any(grepl("pkgType <- \"win.binary\"", content, fixed = TRUE)))
  expect_true(any(grepl("\"renv\"", content, fixed = TRUE)))
})

test_that("the bootstrap accepts only a source checkout of the running studyGenerics version", {
  checkout <- withr::local_tempdir()
  withr::local_envvar(STUDYGENERICS_SOURCE = checkout)
  dir.create(file.path(checkout, "R"))
  description <- file.path(checkout, "DESCRIPTION")
  version <- as.character(getNamespaceVersion("studyGenerics"))
  writeLines(c("Package: studyGenerics", paste("Version:", version)), description)
  expect_equal(studyGenericsSource(character()), normalizePath(checkout, winslash = "/"))

  writeLines(c("Package: otherPackage", paste("Version:", version)), description)
  expect_error(studyGenericsSource(character()), "STUDYGENERICS_SOURCE")
  writeLines(c("Package: studyGenerics", "Version: 9999.0.0"), description)
  expect_error(studyGenericsSource(character()), "STUDYGENERICS_SOURCE")
})

test_that("packageCellar builds a Windows cellar with approximate versions", {
  skip_on_cran()
  project <- withr::local_tempdir()
  path <- file.path(project, "cellar")
  lockfile <- file.path(project, "renv.lock")
  writeLines(
    '{
      "R": {"Version": "4.4.1", "Repositories": [{"Name": "CRAN", "URL": "https://cloud.r-project.org"}]},
      "Packages": {
        "withr": {"Package": "withr", "Version": "3.0.0", "Source": "Repository", "Repository": "CRAN"},
        "rgdal": {"Package": "rgdal", "Version": "1.6-7", "Source": "Repository", "Repository": "CRAN"}
      }
    }',
    lockfile
  )
  packageCellar(path = path, project = project, lockfile = lockfile, targetR = "4.4")
  files <- list.files(path)
  # withr: the version built for Windows / R 4.4; rgdal: archived, exact source
  expect_true(any(grepl("^withr_.*\\.zip$", files)))
  expect_true("rgdal_1.6-7.tar.gz" %in% files)
  cellarLock <- renv::lockfile_read(file.path(path, "cellar.lock"))
  withrFile <- grep("^withr_.*\\.zip$", files, value = TRUE)
  expect_equal(paste0("withr_", cellarLock$Packages$withr$Version, ".zip"), withrFile)
  expect_equal(cellarLock$Packages$rgdal$Version, "1.6-7")
  manifest <- jsonlite::read_json(file.path(path, "cellar.json"))
  expect_equal(manifest$targetR, "4.4")
  expect_equal(manifest$pkgType, "win.binary")
  bootstrapBin <- file.path(path, "bootstrap", "bin", "windows", "contrib", "4.4")
  expect_true(file.exists(file.path(bootstrapBin, "PACKAGES")))
  index <- read.dcf(file.path(bootstrapBin, "PACKAGES"))
  expect_setequal(
    paste0(index[, "Package"], "_", index[, "Version"], ".zip"),
    list.files(bootstrapBin, pattern = "\\.zip$")
  )
  compressed <- gzfile(file.path(bootstrapBin, "PACKAGES.gz"), "rt")
  expect_equal(tryCatch(read.dcf(compressed), finally = close(compressed)), index)
  rds <- readRDS(file.path(bootstrapBin, "PACKAGES.rds"))
  expect_equal(unname(rds[, "Package"]), unname(index[, "Package"]))
  renvZip <- list.files(bootstrapBin, pattern = "^renv_.*\\.zip$", full.names = TRUE)
  expect_true("renv/DESCRIPTION" %in% utils::unzip(renvZip, list = TRUE)$Name)
})
