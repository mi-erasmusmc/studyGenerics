# Run the named code blocks the reader sees, in the order shown in the article.
articleCode <- function(article, chunk, offline = NULL) {
  file <- paste0(article, ".Rmd")
  root <- Sys.getenv("STUDYGENERICS_SOURCE", unset = test_path("..", ".."))
  path <- file.path(root, "vignettes", file)
  if (!file.exists(path)) {
    path <- system.file("doc", file, package = "studyGenerics", mustWork = TRUE)
  }
  lines <- readLines(path, warn = FALSE)
  start <- match(paste0("```{r ", chunk, "}"), lines)
  stopifnot(!is.na(start))
  code <- lines[-seq_len(start)]
  code <- code[seq_len(match("```", code) - 1L)]
  if (!is.null(offline)) code <- gsub("C:/offline", offline, code, fixed = TRUE)
  parse(text = code)
}

test_that("the study package article creates the three objective scripts", {
  eval(articleCode("new_study_package", "create-study"))
  description <- read.dcf(file.path(study_path, "DESCRIPTION"))
  expect_equal(unname(description[1, "Package"]), "P1C1001")
  expect_true(all(file.exists(file.path(study_path, "R", paste0("objective", 1:3, ".R")))))
})

test_that("the cohort example changes only the matching outpatient start date", {
  skip_if_not_installed("CodelistGenerator")
  skip_if_not_installed("CohortConstructor")
  skip_if_not_installed("lubridate")
  eval(articleCode("atlas_to_cohorts", "sample-concepts"))
  eval(articleCode("atlas_to_cohorts", "create-cohorts"))
  counts <- omopgenerics::cohortCount(cdm$diagnoses)
  expect_equal(counts$number_subjects, c(1L, 1L))

  eval(articleCode("atlas_to_cohorts", "adjust-dates"))
  diagnoses <- cdm$diagnoses |>
    dplyr::left_join(omopgenerics::settings(cdm$diagnoses), by = "cohort_definition_id") |>
    dplyr::arrange(cohort_name)
  expect_equal(diagnoses$cohort_name, c("osteoarthritis_of_hip", "osteoarthritis_of_knee"))
  expect_equal(diagnoses$cohort_start_date, as.Date(c("2010-03-31", "2010-01-01")))
  expect_equal(diagnoses$cohort_end_date, rep(as.Date("2010-03-31"), 2))
})

test_that("the ATLAS download produces an importable concept set", {
  for (pkg in c("httr", "RJSONIO", "lubridate", "omopgenerics")) skip_if_not_installed(pkg)
  local_mocked_bindings(
    getConceptSetDefinition = function(conceptSetId, ...) {
      expect_equal(conceptSetId, 5305)
      list(name = "Conditions", expression = list(items = list(list(
        concept = list(CONCEPT_ID = 4L), isExcluded = FALSE,
        includeDescendants = FALSE, includeMapped = FALSE
      ))))
    }
  )
  eval(articleCode("atlas_to_cohorts", "download-concepts"))
  sets <- omopgenerics::importConceptSetExpression(folder, type = "json")
  expect_equal(sets[[1]]$concept_id, 4L)
})

test_that("the air-gapped article installs and runs a study in a fresh library", {
  skip_on_cran()
  skip_if_not_installed("jsonvalidate")
  skip_if_not(currentTargetR() == "4.4")
  mac <- currentTargetOS() == "macos" && R.version$arch == "aarch64"
  skip_if_not(currentTargetOS() == "windows" || mac)
  root <- normalizePath(withr::local_tempdir(), winslash = "/")
  build <- articleCode("air_gapped_study", "build-cellar", root)
  restore <- articleCode("air_gapped_study", "restore-cellar", root)
  install <- articleCode("air_gapped_study", "install-study")
  withr::local_dir(root)
  dir.create("study/R", recursive = TRUE)
  writeLines(c("Package: TrialStudy", "Version: 1.0.0", "Title: Trial Study",
               "Description: An offline example.", "License: CC0", "Author: Test Author",
               "Maintainer: Test Author <test@example.org>", "Imports: withr"), "study/DESCRIPTION")
  writeLines("export(runStudy)", "study/NAMESPACE")
  writeLines("runStudy <- function() withr::with_options(list(width = 99L), getOption('width'))",
             "study/R/runStudy.R")
  withr::local_envvar(
    RENV_PROJECT = NA, RENV_PATHS_LIBRARY = NA,
    RENV_PATHS_ROOT = file.path(root, "online"),
    RENV_PATHS_LIBRARY_ROOT = file.path(root, "online-library"),
    RENV_CONFIG_AUTOLOADER_ENABLED = "TRUE"
  )
  renv::init(project = "study", bare = TRUE, load = FALSE, restart = FALSE)
  renv::lockfile_write(list(
    R = list(Version = as.character(getRversion()),
             Repositories = c(CRAN = "https://cloud.r-project.org")),
    Packages = list(withr = list(
      Package = "withr", Version = "3.0.0", Source = "Repository", Repository = "CRAN"
    ))
  ), "study/renv.lock")

  # On Apple silicon, use the internal Mac target to exercise the same installer.
  if (mac) {
    buildCellar <- createCellar
    local_mocked_bindings(createCellar = function(..., targetOS) {
      buildCellar(..., targetOS = "macos")
    })
  }
  eval(build)
  withr::local_envvar(
    # The offline sessions must not inherit the check process's project or library.
    R_CMD = NA, R_LIBS = NA, R_LIBS_USER = withr::local_tempdir(),
    RENV_CONFIG_USER_PROFILE = "FALSE",
    RENV_PATHS_ROOT = file.path(root, "offline"),
    RENV_PATHS_LIBRARY_ROOT = file.path(root, "libraries"),
    http_proxy = "http://127.0.0.1:1", https_proxy = "http://127.0.0.1:1"
  )
  # Run each step in a separate R session, as on the offline machine.
  writeLines(unlist(lapply(restore, deparse)), "restore.R")
  writeLines(c('source(".Rprofile")',
               'stopifnot(startsWith(normalizePath(.libPaths()[1]), normalizePath("../libraries")))',
               unlist(lapply(install, deparse)),
               "stopifnot(TrialStudy::runStudy() == 99L)"), "study/run.R")
  rscript <- file.path(
    R.home("bin"),
    if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript"
  )
  expect_equal(system2(rscript, c("--vanilla", "cellar/bootstrap/INSTALL.R")), 0L)
  expect_equal(system2(rscript, c("--vanilla", "restore.R")), 0L)
  withr::local_dir("study")
  expect_equal(system2(rscript, c("--vanilla", "run.R")), 0L)
})

test_that("the study execution article produces a usable archive", {
  skip_if_not_installed("PatientProfiles")
  skip_if_not_installed("readr")
  skip_if_not_installed("CohortCharacteristics")
  skip_if_not_installed("visOmopResults")
  skip_if_not_installed("omopgenerics", "1.4.1")
  eval(articleCode("study_execution", "define-study"))
  eval(articleCode("study_execution", "run-study"))
  expect_true(file.exists(archive))
  expect_true("results_IPCI/log.txt" %in% utils::unzip(archive, list = TRUE)$Name)
  incoming <- dirname(archive)
  eval(articleCode("results_to_tables", "import-archives"))
  expect_identical(unique(results$cdm_name), "IPCI")
  expect_equal(sort(as.numeric(results$estimate_value[results$estimate_name == "mean"])),
               c(52.5, 62.5))
  eval(articleCode("results_to_tables", "results-table"))
  expect_identical(names(ageTable)[4:5], c("IPCI\nNew users", "IPCI\nPrior users"))
})

test_that("the two-site table has the expected country order, labels and means", {
  for (pkg in c("PatientProfiles", "CohortCharacteristics", "readr", "visOmopResults")) {
    skip_if_not_installed(pkg)
  }
  skip_if_not_installed("omopgenerics", "1.4.1")
  eval(articleCode("results_to_tables", "example-archives"))
  eval(articleCode("results_to_tables", "import-archives"))
  eval(articleCode("results_to_tables", "results-table"))
  expect_identical(databases, c("SIDIAP", "IPCI"))
  expect_identical(names(ageTable)[4:7], c(
    "SIDIAP\nNew users", "SIDIAP\nPrior users", "IPCI\nNew users", "IPCI\nPrior users"
  ))
  means <- ageTable[ageTable[["Variable name"]] == "age", 4:7]
  expect_equal(as.numeric(unlist(means)), c(57.5, 67.5, 52.5, 62.5))
})

test_that("the medication tables show the requested order and paired counts and percentages", {
  for (pkg in c("PatientProfiles", "CohortCharacteristics", "visOmopResults")) {
    skip_if_not_installed(pkg)
  }
  skip_if_not_installed("omopgenerics", "1.4.1")
  eval(articleCode("results_to_tables", "order-medications"))
  expect_identical(medTable$Sex, rep(c("Male", "Female", "overall"), each = 3))
  expect_identical(medTable[["Variable level"]], rep(c("B", "A", "C"), 3))
  eval(articleCode("results_to_tables", "rank-medications"))
  expect_identical(rankedTable[["Variable level"]], c("B", "C", "A"))
  expect_identical(rankedTable[["New users"]], c("5 (50.00%)", "3 (30.00%)", "2 (20.00%)"))
})

test_that("the GitHub article uses the issue branch and returns to updated develop", {
  skip_if_not_installed("gh")
  skip_if_not_installed("gert")
  steps <- lapply(c("check-repository", "open-issue", "open-pr", "return-develop"),
                  function(chunk) articleCode("github_workflow", chunk))
  # Both repositories are local. Only GitHub API calls are simulated.
  root <- withr::local_tempdir()
  origin <- file.path(root, "origin.git")
  repo <- file.path(root, "study")
  gert::git_init(origin, bare = TRUE)
  gert::git_init(repo)
  withr::local_dir(repo)
  gert::git_config_set("user.name", "Study developer")
  gert::git_config_set("user.email", "developer@example.org")
  gert::git_remote_add(origin)
  writeLines("Study", "README.md")
  gert::git_add("README.md")
  gert::git_commit("Set up study")
  if (gert::git_branch() != "develop") gert::git_branch_create("develop")
  gert::git_push(remote = "origin", set_upstream = TRUE)

  local_mocked_bindings(
    gh_tree_remote = function() list(username = "team", repo = "study"),
    gh_token_exists = function() TRUE,
    gh = function(endpoint, ...) {
      if (endsWith(endpoint, "/issues")) {
        return(structure(list(number = 42L, html_url = "https://example.org/issues/42"),
                         class = "gh_response"))
      }
      expect_true(endsWith(endpoint, "/pulls"))
      expect_identical(list(...)$base, "develop")
      expect_identical(list(...)$head, "42_add_study")
      expect_identical(list(...)$body, "Closes #42")
      structure(list(html_url = "https://example.org/pull/43"), class = "gh_response")
    },
    .package = "gh"
  )
  eval(steps[[1]])
  eval(steps[[2]])
  expect_identical(gert::git_branch(), "42_add_study")
  writeLines("Outcome", "outcome.R")
  gert::git_add("outcome.R")
  gert::git_commit("Add study outcome")
  gert::git_push()
  eval(steps[[3]])
  expect_identical(pull, "https://example.org/pull/43")
  gert::git_push(remote = "origin", refspec = "refs/heads/42_add_study:refs/heads/develop")
  eval(steps[[4]])
  expect_identical(gert::git_branch(), "develop")
  expect_true(file.exists("outcome.R"))
})
