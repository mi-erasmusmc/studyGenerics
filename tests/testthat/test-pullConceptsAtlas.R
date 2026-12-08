test_that("pullConceptsAtlas downloads concept sets and saves valid JSON files", {
  skip_on_cran()
  skip_if(
    !nzchar(Sys.getenv("ATLAS_TOKEN")),
    "ATLAS_TOKEN is not set; live test skipped"
  )
  for (package in c("httr", "RJSONIO", "lubridate", "rlang")) {
    skip_if_not_installed(package)
  }

  outputDir <- withr::local_tempdir()

  downloaded_concepts <- pullConceptsAtlas(
    conceptSetList = c(5305, 5293),
    conceptSetType = "cancer_cohorts",
    outputDir = outputDir,
    baseUrl = "https://atlas.darwin-eu.org/WebAPI",
    deletePrevious = TRUE,
    patternToRemove = c("p4-c4-002", "onconet", "hierarchy_based")
  )

  # Expect both lung cancer concept sets and their saved definitions.
  expect_equal(downloaded_concepts$conceptSetId, c(5305, 5293))
  expect_true(all(grepl("lung_cancer", downloaded_concepts$fileName)))

  for (file_name in downloaded_concepts$fileName) {
    output <- file.path(
      outputDir, "cancer_cohorts", file_name
    )
    expect_true(file.exists(output))
    definition <- jsonlite::fromJSON(output, simplifyVector = FALSE)
    expect_true("items" %in% names(definition))
    expect_gt(length(definition$items), 0)
  }
})

test_that("refreshing an ATLAS category replaces only that folder", {
  for (package in c("httr", "RJSONIO", "lubridate", "rlang")) {
    skip_if_not_installed(package)
  }
  local_mocked_bindings(
    getConceptSetDefinition = function(...) {
      list(name = "New", expression = list(items = list()))
    }
  )
  output <- withr::local_tempdir()
  conditions <- file.path(output, "categories", "conditions")
  drugs <- file.path(output, "categories", "drugs")
  dir.create(file.path(conditions, "empty"), recursive = TRUE)
  dir.create(drugs)
  writeLines("old", file.path(conditions, "old.json"))
  writeLines("hidden", file.path(conditions, ".previous"))
  writeLines("drugs", file.path(drugs, "keep.json"))
  writeLines("root", file.path(output, "keep.txt"))

  pullConceptsAtlas(1, "categories/conditions", output)

  expect_equal(list.files(conditions, all.files = TRUE, no.. = TRUE), "new.json")
  expect_equal(readLines(file.path(drugs, "keep.json")), "drugs")
  expect_equal(readLines(file.path(output, "keep.txt")), "root")
})

test_that("ATLAS downloads create the category and can preserve previous files", {
  for (package in c("httr", "RJSONIO", "lubridate", "rlang")) {
    skip_if_not_installed(package)
  }
  local_mocked_bindings(
    getConceptSetDefinition = function(conceptSetId, ...) {
      list(name = paste("Set", conceptSetId), expression = list(items = list()))
    }
  )
  output <- file.path(withr::local_tempdir(), "concept_sets")

  pullConceptsAtlas(1, "conditions", output)
  pullConceptsAtlas(2, "conditions", output, deletePrevious = FALSE)

  expect_equal(list.files(file.path(output, "conditions")), c("set_1.json", "set_2.json"))
})

test_that("a category cannot target the output directory or its parent", {
  for (package in c("httr", "RJSONIO", "lubridate", "rlang")) {
    skip_if_not_installed(package)
  }
  local_mocked_bindings(getConceptSetDefinition = function(...) stop("Unexpected download"))
  parent <- withr::local_tempdir()
  output <- file.path(parent, "concept_sets")
  dir.create(output)
  writeLines("keep", file.path(output, "keep.txt"))
  writeLines("parent", file.path(parent, "keep.txt"))

  for (category in c("", ".", "..", "conditions/..", parent)) {
    expect_error(pullConceptsAtlas(1, category, output), "conceptSetType")
  }
  expect_equal(readLines(file.path(output, "keep.txt")), "keep")
  expect_equal(readLines(file.path(parent, "keep.txt")), "parent")
})

test_that("a linked directory cannot take a category outside the output directory", {
  for (package in c("httr", "RJSONIO", "lubridate", "rlang")) {
    skip_if_not_installed(package)
  }
  output <- withr::local_tempdir()
  local_mocked_bindings(getConceptSetDefinition = function(...) stop("Unexpected download"))
  outside <- withr::local_tempdir()
  writeLines("keep", file.path(outside, "keep.txt"))
  linked <- suppressWarnings(file.symlink(outside, file.path(output, "linked")))
  skip_if_not(linked, "Needs directory symlinks")

  expect_error(pullConceptsAtlas(1, "linked", output), "conceptSetType")
  expect_error(pullConceptsAtlas(1, "linked/new", output), "conceptSetType")
  expect_equal(list.files(outside), "keep.txt")
  expect_equal(readLines(file.path(outside, "keep.txt")), "keep")
})
