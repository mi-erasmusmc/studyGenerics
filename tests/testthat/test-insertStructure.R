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
  expect_equal(readLines(file.path(testProject, "README.Rmd")), defaultContentREADME("P1C1001"))
  expect_equal(readLines(file.path(testProject, "instructions.md")), defaultContentInstructions("P1C1001"))
  expect_true(file.exists(file.path(testProject, "LICENSE.md")))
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
