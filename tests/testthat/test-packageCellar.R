test_that("packageCellar saves single cran and github package to cellar", {
  skip_on_cran()
  # PREP ----------
  # renv::lockfile_create(
  #   libpaths = .libPaths(),
  #   packages = c("DarwinShinyModules", "dplyr")
  # ) |> 
  #   renv::lockfile_write(
  #     file = testthat::test_path(
  #       "data",
  #       "renv.lock"
  #     )
  #   )
  testLockfile <- testthat::test_path(
    "data",
    "renv.lock"
  )
  checkmate::assertFileExists(testLockfile)
  testProject <- withr::local_tempdir()
  renv::init(
    project = testProject,
    load = FALSE
  ) 
  file.copy(
    from = testLockfile,
    to = testProject,
    overwrite = TRUE
  )
  # EXECUTION -------
  usethis::with_project(testProject, {
    cellar_path <- file.path(
      testProject,
      "renv",
      "cellar"
    )
    expect_no_error(
      packageCellar(
        path = cellar_path
      )
    )
    # TEST ------------
    list.files(
      cellar_path
    ) |> 
      stringr::str_detect("DarwinShinyModules_260ebe58bc7d5e13fcdc8bc4254749abc85f0320.tar.gz") |>
      any() |>
      expect_true()
    # Windows binaries, adjusted lockfile, manifest and bootstrap
    list.files(cellar_path, pattern = "\\.zip$") |>
      length() |>
      expect_gt(0)
    expect_true(file.exists(file.path(cellar_path, "cellar.lock")))
    manifest <- jsonlite::read_json(file.path(cellar_path, "cellar.json"))
    expect_equal(manifest$targetOS, "windows")
    expect_true(file.exists(file.path(cellar_path, "bootstrap", "INSTALL.R")))
    list.files(
      file.path(cellar_path, "bootstrap", "src", "contrib"),
      pattern = "^studyGenerics_.*\\.tar\\.gz$"
    ) |>
      length() |>
      expect_equal(1)
    # EXIT ------------
  })
  unlink(
    testProject,
    recursive = TRUE
  )
  })

test_that("packageCellar saves single github package to cellar", {
  skip_on_cran()
  testLockfile <- testthat::test_path(
    "data",
    "renv.lock"
  )
  checkmate::assertFileExists(testLockfile)
  testProject <- withr::local_tempdir()
  renv::init(
    project = testProject,
    load = FALSE
  ) 
  file.copy(
    from = testLockfile,
    to = testProject,
    overwrite = TRUE
  )
  # EXECUTION -------
  usethis::with_project(testProject, {
    cellar_path <- file.path(
      testProject,
      "renv",
      "cellar"
    )
    packageCellar(
      path = cellar_path,
      type = "github"
    )
    # TEST ------------
    list.files(
      cellar_path
    ) |> 
      stringr::str_detect(
        "DarwinShinyModules"
      ) |> 
      any() |> 
      expect_true()
  })
  # EXIT ------------
  unlink(
    testProject,
    recursive = TRUE
  )
  })

test_that("retrieveGithub packages to cellar", {
  skip_on_cran()
  testLockfile <- testthat::test_path(
     "data",
     "renv.lock"
    )
  testCellarDir <- file.path(
    tempdir(),
    "test_cellar"
  )
  dir.create(testCellarDir)
  retrieveGithub(
    lockfile = testLockfile,
    path = testCellarDir
  )
  list.files(
    testCellarDir
  ) |> 
    stringr::str_detect(
      "DarwinShinyModules"
    ) |> 
    any() |> 
    expect_true()
  unlink(
    testCellarDir,
    recursive = TRUE
  )
})

test_that("packageList git repostitories", {
  testLockfile <- testthat::test_path(
     "data",
     "renv.lock"
    )
  packageList(
    lockfile = testLockfile,
    type = "github"
  ) |> 
    expect_equal(
      list(
        DarwinShinyModules = list(
          Version = "0.7.1",
          RemoteRepo = "DarwinShinyModules", 
          RemoteUsername = "darwin-eu", RemoteHost = "api.github.com",
          RemoteSha = "260ebe58bc7d5e13fcdc8bc4254749abc85f0320",
          Hash = "89f480bbf075d972b4d92a5db35265f0", Requirements = c("DT", 
          "R", "R6", "checkmate", "dplyr", "flextable", "ggplot2", 
          "gt", "mirai", "plotly", "promises", "purrr", "qs2", "reactable", 
          "rlang", "shiny", "shinyWidgets", "stringr", "visOmopResults"
        )
      )
    )
  )
})

test_that("extractGithubList", {
  testLockfile <- testthat::test_path(
    "data",
    "renv.lock"
  )
  lockfile_data <- renv::lockfile_read(
    file = testLockfile
  )
  extractGithubList(lockfile_data$Packages) |> 
    expect_equal(
      list(
        DarwinShinyModules = list(
          Version = "0.7.1",
          RemoteRepo = "DarwinShinyModules", 
          RemoteUsername = "darwin-eu", RemoteHost = "api.github.com",
          RemoteSha = "260ebe58bc7d5e13fcdc8bc4254749abc85f0320",
          Hash = "89f480bbf075d972b4d92a5db35265f0", Requirements = c("DT", 
          "R", "R6", "checkmate", "dplyr", "flextable", "ggplot2", 
          "gt", "mirai", "plotly", "promises", "purrr", "qs2", "reactable", 
          "rlang", "shiny", "shinyWidgets", "stringr", "visOmopResults"
        )
      )
    )
  )
})

test_that("downloadGithub package to cellar", {
  skip_on_cran()
  testLockfile <- testthat::test_path(
    "data",
    "renv.lock"
  )
  checkmate::assertFileExists(testLockfile)
  testCellarDir <- file.path(
    tempdir(),
    "test_cellar"
  )
  dir.create(testCellarDir)
  packageList(
    lockfile = testLockfile,
    type = "github"
  ) |> 
    downloadGithub(
    path = testCellarDir
  )
  list.files(
    testCellarDir
  ) |> 
    stringr::str_detect(
      "DarwinShinyModules"
    ) |> 
    any() |> 
    expect_true()

  unlink(
    testCellarDir,
    recursive = TRUE
  )
})

test_that("installCellar restores the locked version from the supplied cellar", {
  skip_on_cran()
  project <- withr::local_tempdir()
  cellar <- withr::local_tempdir()
  library <- file.path(project, "library")
  source <- withr::local_tempdir()
  package <- file.path(source, "cellarfixture")
  dir.create(package)
  writeLines(c(
    "Package: cellarfixture",
    "Version: 1.2.3",
    "Title: Offline Restore Fixture",
    "Description: A local package for testing offline restore.",
    "Author: Test Author",
    "Maintainer: Test Author <test@example.org>",
    "License: CC0"
  ), file.path(package, "DESCRIPTION"))
  file.create(file.path(package, "NAMESPACE"))
  withr::with_dir(source, utils::tar(
    file.path(cellar, "cellarfixture_1.2.3.tar.gz"),
    "cellarfixture", compression = "gzip", tar = "internal"
  ))

  repo <- "http://127.0.0.1:1"
  withr::local_envvar(c(
    RENV_CONFIG_REPOS_OVERRIDE = repo,
    RENV_PATHS_CELLAR = withr::local_tempdir()
  ))
  jsonlite::write_json(list(
    R = list(Version = as.character(getRversion()), Repositories = list(list(Name = "CRAN", URL = repo))),
    Packages = list(cellarfixture = list(
      Package = "cellarfixture", Version = "1.2.3", Source = "Repository", Repository = "CRAN"
    ))
  ), file.path(project, "renv.lock"), auto_unbox = TRUE)

  before <- Sys.getenv(c("RENV_PATHS_CELLAR", "RENV_PATHS_LIBRARY"))
  installCellar(path = cellar, project = project, library = library)

  expect_equal(as.character(utils::packageVersion("cellarfixture", lib.loc = library)), "1.2.3")
  expect_identical(Sys.getenv(names(before)), before)
  expect_true(renv::settings$use.cache(project = project))
})
