test_that("each included concept keeps its descendants after set-wide exclusions", {
  skip_if_not_installed("CodelistGenerator")
  cdm <- CodelistGenerator::mockVocabRef()
  conceptSet <- omopgenerics::newConceptSetExpression(list(
    conditions = dplyr::tibble(
      concept_id = c(1L, 3L, 6L, 4L),
      descendants = c(TRUE, TRUE, FALSE, FALSE),
      excluded = c(FALSE, FALSE, FALSE, TRUE)
    )
  ))

  result <- codelistByConcept(cdm, conceptSet)
  expect_s3_class(result, "codelist")
  expect_named(result, c("Arthritis", "Musculoskeletal disorder", "Osteonecrosis"))
  expect_identical(result[["Musculoskeletal disorder"]], c(1L, 2L, 3L, 5L))
  expect_identical(result[["Arthritis"]], c(3L, 5L))
  expect_identical(result[["Osteonecrosis"]], 6L)
})

test_that("excluding a branch can empty an included entry", {
  skip_if_not_installed("CodelistGenerator")
  cdm <- CodelistGenerator::mockVocabRef()
  conceptSet <- omopgenerics::newConceptSetExpression(list(
    conditions = dplyr::tibble(
      concept_id = c(1L, 3L, 4L), descendants = c(TRUE, TRUE, FALSE),
      excluded = c(FALSE, TRUE, FALSE)
    )
  ))

  result <- codelistByConcept(cdm, conceptSet)
  expect_named(result, c("Musculoskeletal disorder", "Osteoarthritis of knee"))
  expect_identical(result[["Musculoskeletal disorder"]], 1:2)
  expect_identical(result[["Osteoarthritis of knee"]], integer())
})

test_that("different IDs with the same name survive and repeated IDs combine", {
  skip_if_not_installed("CodelistGenerator")
  cdm <- CodelistGenerator::mockVocabRef()
  conceptSet <- omopgenerics::newConceptSetExpression(list(
    conditions = dplyr::tibble(
      concept_id = c(3L, 3L, 17L), descendants = c(FALSE, TRUE, FALSE)
    )
  ))

  result <- codelistByConcept(cdm, conceptSet)
  expect_named(result, c("Arthritis [17]", "Arthritis [3]"))
  expect_identical(result[["Arthritis [3]"]], 3:5)
  expect_identical(result[["Arthritis [17]"]], 17L)
})

test_that("missing vocabulary concepts are reported and skipped", {
  skip_if_not_installed("CodelistGenerator")
  cdm <- CodelistGenerator::mockVocabRef()
  conceptSet <- omopgenerics::newConceptSetExpression(list(
    drugs = dplyr::tibble(concept_id = c(19L, 999L), descendants = TRUE)
  ))

  expect_warning(result <- codelistByConcept(cdm, conceptSet), "999")
  expect_named(result, "Other ingredient")
  expect_identical(result[[1]], c(13L, 19L))
})

test_that("only a single concept set with supported flags is accepted", {
  skip_if_not_installed("CodelistGenerator")
  cdm <- CodelistGenerator::mockVocabRef()
  row <- dplyr::tibble(concept_id = 1L, excluded = TRUE)
  excluded <- omopgenerics::newConceptSetExpression(list(a = row))
  expect_identical(codelistByConcept(cdm, excluded), omopgenerics::emptyCodelist())

  multiple <- omopgenerics::newConceptSetExpression(list(a = row, b = row))
  expect_error(codelistByConcept(cdm, multiple), "one concept set")
  row$mapped <- TRUE
  mapped <- omopgenerics::newConceptSetExpression(list(a = row))
  expect_error(codelistByConcept(cdm, mapped), "[Mm]apped")
})
