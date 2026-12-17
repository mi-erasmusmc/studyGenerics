test_that("insertStructure creates the study and declares its dependencies offline", {
  local_mocked_bindings(
    init = function(...) stop("Unexpected renv initialization"),
    install = function(...) stop("Unexpected package installation"),
    .package = "renv"
  )
  testParent <- withr::local_tempdir()
  testProject <- file.path(testParent, "P1-C1-001")
  dir.create(testProject)
  insertStructure(
    studyName = "P1-C1-001",
    path = testProject,
    n_obj = 3
  )
  expected_imports <- c(
    "omopgenerics",
    "PhenotypeR",
    "DrugExposureDiagnostics",
    "CohortConstructor",
    "IncidencePrevalence",
    "DrugUtilisation",
    "CohortCharacteristics",
    "CohortSurvival",
    "visOmopResults",
    "readr",
    "DarwinShinyModules"
  )
  description <- read.dcf(file.path(testProject, "DESCRIPTION"))
  expect_equal(unname(description[1, "Package"]), "P1C1001")
  expect_false(dir.exists(file.path(testParent, "P1C1001")))
  imports <- trimws(strsplit(description[1, "Imports"], ",", fixed = TRUE)[[1]])
  expect_setequal(imports, expected_imports)
  expect_equal(unname(description[1, "Remotes"]), "darwin-eu/DarwinShinyModules")
  # Expect inserted docs
  expect_true(file.exists(file.path(testProject, "NEWS.md")))
  readme <- readLines(file.path(testProject, "README.Rmd"))
  expect_equal(readme, defaultContentREADME("P1C1001"))
  expect_true("archiving/execution/01. Data/" %in% readme)
  expect_equal(readLines(file.path(testProject, "instructions.md")), defaultContentInstructions("P1C1001"))
  expect_true(file.exists(file.path(testProject, "LICENSE.md")))
  data_dirs <- c("archiving", "extras/shiny/results", "extras/shiny/results_diagnostics")
  git_ignore <- readLines(file.path(testProject, ".gitignore"))
  build_ignore <- readLines(file.path(testProject, ".Rbuildignore"))
  expect_true(all(paste0(data_dirs, "/") %in% git_ignore))
  expect_true(all(paste0("^", data_dirs, "$") %in% build_ignore))
  # Expect inserted study files
  expect_true(dir.exists(file.path(testProject, "R")))
  r_files <- length(list.files(file.path(testProject, "R")))
  expect_equal(r_files, 9)
  readLines(file.path(testProject, "R", "createCohorts.R")) |>
    expect_equal(createCohortsFun())
  readLines(file.path(testProject, "R", "runStudy.R")) |>
    expect_equal(runStudyFun(n_obj = 3))
  readLines(file.path(testProject, "R", "runDiagnostics.R")) |>
    expect_equal(runDiagnosticsFun())
  readLines(file.path(testProject, "R", "mergeResults.R")) |>
    expect_equal(mergeResultsFun())
  expect_false(file.exists(file.path(testProject, "R", "merge.R")))
  expect_true(file.exists(file.path(testProject, "tests", "testthat", "test-mergeResults.R")))
  expect_false(file.exists(file.path(testProject, "R", "hello.R")))
  expect_false(file.exists(file.path(testProject, "man", "hello.Rd")))
  expect_true(dir.exists(file.path(testProject, "inst")))
  expect_true(dir.exists(file.path(testProject, "inst", "cohorts")))
  expect_true(dir.exists(file.path(testProject, "inst", "concept_sets")))
  expect_true(dir.exists(file.path(testProject, "extras")))
  expect_equal(readLines(file.path(testProject, "extras", "CodeToRun.R")), defaultContentCodeToRun("P1C1001"))
  expect_true(file.exists(file.path(testProject, "extras", "pullConceptSetsFromAtlas.R")))
  # Expect inserted tests
  for (script in list.files(file.path(testProject, "R"))) {
    if (script == "globals.R") {
      next
    } else{
      expect_true(file.exists(file.path(testProject, paste0("tests/testthat/test-", script))))
    }
  }
})

test_that("generated merge functions keep study and diagnostic summaries separate", {
  skip_if_not_installed("omopgenerics", "1.4.1")
  skip_if_not_installed("readr")
  skip_if_not_installed("PatientProfiles")

  project <- withr::local_tempdir()
  insertStructure("P1-C1-001", project)
  source(file.path(project, "R", "mergeResults.R"), local = TRUE)
  incoming <- file.path(project, "archiving", "execution", "01. Data", "01. Run 1")
  shiny <- file.path(project, "extras", "shiny")
  dir.create(incoming, recursive = TRUE)
  expect_error(mergeStudy(incoming, shiny), class = "No files found")
  expect_error(mergeDiagnostics(incoming, shiny), class = "No files found")

  outputDir <- withr::local_tempdir()
  for (dbname in c("IPCI", "SIDIAP")) {
    partner <- file.path(incoming, dbname)
    dir.create(partner)
    dirs <- createResultsDir(outputDir, dbname)
    patients <- dplyr::tibble(subject_id = 1:12, age = 50:61 + 5 * (dbname == "SIDIAP"))
    study <- PatientProfiles::summariseResult(patients, variables = "age", estimates = "mean") |>
      dplyr::mutate(cdm_name = dbname)
    diagnostics <- PatientProfiles::summariseResult(patients, variables = "age", estimates = "max") |>
      dplyr::mutate(cdm_name = dbname)
    omopgenerics::exportSummarisedResult(
      diagnostics, path = dirs$resultsDir, fileName = "diagnostics_{cdm_name}_{date}.csv"
    )
    zip::zip(
      zipfile = file.path(partner, paste0("results_diagnostics_", dbname, "_20261201.zip")),
      files = dirs$resultsDirName, root = outputDir
    )

    # Reusing the partner output folder leaves the diagnostics CSV in the study ZIP.
    omopgenerics::exportSummarisedResult(study, path = dirs$resultsDir)
    archive <- zipStudyFiles(outputDir, dirs$resultsDirName, dbname)
    file.copy(file.path(dirs$resultsDir, archive), partner)
  }

  archives <- list.files(incoming, full.names = TRUE, recursive = TRUE)
  original <- tools::md5sum(archives)
  expect_error(mergeStudy(incoming, shiny, recursive = FALSE), class = "No files found")
  expect_error(mergeStudy(incoming, shiny, pattern = "results_diagnostics_"), "No matching result CSV")
  expect_false(dir.exists(shiny))

  mergeStudy(incoming, shiny)
  mergeDiagnostics(incoming, shiny)
  study <- readRDS(file.path(shiny, "results", "study.rds"))
  diagnostics <- readRDS(file.path(shiny, "results_diagnostics", "diagnostics.rds"))
  for (result in list(study, diagnostics)) {
    expect_s3_class(result, "summarised_result")
    expect_setequal(result$cdm_name, c("IPCI", "SIDIAP"))
  }
  means <- study$estimate_value[study$estimate_name == "mean"]
  expect_equal(sort(as.numeric(means)), c(55.5, 60.5))
  expect_false("max" %in% study$estimate_name)
  maxima <- diagnostics$estimate_value[diagnostics$estimate_name == "max"]
  expect_equal(sort(as.numeric(maxima)), c(61, 66))
  expect_false("mean" %in% diagnostics$estimate_name)
  expect_identical(tools::md5sum(archives), original)
})

test_that("insertStructure creates a package without a DARWIN study number", {
  path <- withr::local_tempdir()
  expect_warning(
    insertStructure("Example Study", path),
    "DARWIN study number"
  )
  description <- read.dcf(file.path(path, "DESCRIPTION"))
  expect_equal(unname(description[1, "Package"]), "ExampleStudy")
  expect_true(file.exists(file.path(path, "R", "runStudy.R")))
})

test_that("insertStructure rejects invalid package names", {
  path <- withr::local_tempdir()
  expect_error(insertStructure("123Study", path), "valid R package name")
  expect_false(file.exists(file.path(path, "DESCRIPTION")))
})

test_that("runStudyFun creates a workflow for each objective", {
  workflow <- runStudyFun(n_obj = 2)

  expect_true("  objective1_results <- objective1(" %in% workflow)
  expect_true("  objective2_results <- objective2(" %in% workflow)
  expect_false(any(grepl("objective3", workflow)))
})

test_that("the PostgreSQL example passes the server address as host", {
  instructions <- trimws(defaultContentInstructions("P1C1001"))
  expect_true("host = server," %in% instructions)
  expect_false("server = server," %in% instructions)
})
