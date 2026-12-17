test_that("patterns select whole sets by name in their original order", {
  sets <- list(
    lung_cancer_surgery = c(1L, 2L),
    bladder_cancer_chemotherapy = 3L,
    bladder_cancer_surgery = 4L,
    breast_cancer_surgery = 5L
  )

  expect_identical(filterConcepts(sets, "chemotherapy"), sets[2])
  expect_identical(filterConcepts(sets, "bladder"), sets[2:3])
  expect_identical(filterConcepts(sets, "^(lung|bladder).*_surgery$"), sets[c(1, 3)])
  expect_identical(filterConcepts(sets, "Bladder"), sets[0])
})

test_that("filtering a codelist preserves its class and concept IDs", {
  skip_if_not_installed("omopgenerics")
  codes <- omopgenerics::newCodelist(list(
    bladder_surgery = c(1L, 2L),
    breast_surgery = 3L
  ))

  result <- filterConcepts(codes, "bladder")
  expect_s3_class(result, "codelist")
  expect_identical(result, codes["bladder_surgery"])
  expect_identical(filterConcepts(codes, "lung"), codes[0])
})

test_that("filtering a concept set expression preserves its flags", {
  skip_if_not_installed("omopgenerics")
  sets <- omopgenerics::newConceptSetExpression(list(
    bladder_surgery = dplyr::tibble(
      concept_id = c(1L, 2L),
      descendants = c(TRUE, FALSE),
      excluded = c(FALSE, TRUE)
    ),
    breast_surgery = dplyr::tibble(concept_id = 3L)
  ))

  result <- filterConcepts(sets, "bladder")
  expect_s3_class(result, "concept_set_expression")
  expect_identical(result, sets["bladder_surgery"])
  expect_identical(filterConcepts(sets, "lung"), sets[0])
})

test_that("filtering requires named sets and one non-empty pattern", {
  sets <- list(surgery = 1L)
  expect_error(filterConcepts(list(1L), "surgery"), "codelist")
  expect_error(filterConcepts(sets, NA_character_), "pattern")
  expect_error(filterConcepts(sets, ""), "pattern")
  expect_error(filterConcepts(sets, c("surgery", "therapy")), "pattern")
})
