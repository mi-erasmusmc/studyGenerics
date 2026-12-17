test_that("databases and strata appear in the requested order in the table", {
  for (pkg in c("PatientProfiles", "CohortCharacteristics", "visOmopResults")) {
    skip_if_not_installed(pkg)
  }
  skip_if_not_installed("omopgenerics", "1.4.1")
  result <- dplyr::tibble(
    subject_id = 1:3, cohort_name = "A", sex = c("Female", "Female", "Male")
  ) |>
    PatientProfiles::summariseResult(group = "cohort_name", strata = "sex", variables = character()) |>
    asCohortCharacteristicsResult() |>
    dplyr::mutate(cdm_name = "GiBleed")
  result <- omopgenerics::bind(result, dplyr::mutate(result, cdm_name = "my cdm"))

  ordered <- arrangeSummarisedResult(result, order = list(
    cdm_name = c("my cdm", "GiBleed"), strata_level = c("Male", "Female", "overall")
  ))
  expect_s3_class(ordered, "summarised_result")
  expect_identical(omopgenerics::settings(ordered), omopgenerics::settings(result))
  tab <- CohortCharacteristics::tableCharacteristics(
    ordered, type = "tibble", .options = list(includeHeaderName = FALSE, includeHeaderKey = FALSE)
  )
  expect_identical(tail(names(tab), 2), c("my cdm\nA", "GiBleed\nA"))
  subjects <- tab[tab[["Variable name"]] == "number subjects", ]
  expect_identical(subjects$Sex, c("Male", "Female", "overall"))
  expect_equal(as.numeric(subjects[["my cdm\nA"]]), c(1, 2, 3))
})

test_that("medication ordering keeps unspecified labels and missing levels intact", {
  skip_if_not_installed("omopgenerics", "1.4.1")
  result <- dplyr::tibble(
    result_id = 1L, cdm_name = "IPCI", group_name = "cohort_name", group_level = "A",
    strata_name = "overall", strata_level = "overall",
    variable_name = c("A", "B", "B", "C", "B", "B", "B"),
    variable_level = c("A1", "B1", "B3", "C1", "B2", NA, "B4"),
    estimate_name = "count", estimate_type = "integer", estimate_value = as.character(1:7),
    additional_name = "overall", additional_level = "overall"
  ) |>
    omopgenerics::newSummarisedResult()
  ordered <- arrangeSummarisedResult(result, list(
    variable_name = c("B", "A", "C"), variable_level = c("B2", "B1")
  ))
  expect_identical(ordered, result[c(5, 2, 3, 6, 7, 1, 4), ])
  expect_error(arrangeSummarisedResult(result, list(c("B", "A"))), "order")
  expect_error(arrangeSummarisedResult(result, list(misspelled = "B")), "misspelled")
})

test_that("numeric sorting keeps counts paired, including ties and suppressed or missing estimates", {
  skip_if_not_installed("omopgenerics", "1.4.1")
  result <- dplyr::tibble(
    result_id = 1L, cdm_name = "IPCI", group_name = "cohort_name", group_level = "A",
    strata_name = "overall", strata_level = "overall", variable_name = "med",
    variable_level = c("A", "B", "C", "D", "E", "F", "A", "B", "C", "D", "E"),
    estimate_name = rep(c("count", "percentage"), c(6, 5)),
    estimate_type = rep(c("integer", "percentage"), c(6, 5)),
    estimate_value = c("9", "-", "30", "30", "12", "15", "9", "-", "30", "30", NA),
    additional_name = "overall", additional_level = "overall"
  ) |>
    omopgenerics::newSummarisedResult()

  expect_no_warning(ordered <- arrangeByEstimate(result, "percentage"))
  expect_identical(ordered, result[c(3, 9, 4, 10, 1, 7, 2, 8, 5, 11, 6), ])
  ascending <- arrangeByEstimate(result, "percentage", descending = FALSE)
  expect_identical(ascending, result[c(1, 7, 3, 9, 4, 10, 2, 8, 5, 11, 6), ])
  expect_identical(unique(arrangeByEstimate(result, "count")$variable_level),
                   c("C", "D", "F", "E", "A", "B"))
  expect_error(arrangeByEstimate(result, "mean"), "mean")
  expect_error(arrangeByEstimate(result, "count", descending = NA), "descending")
})

test_that("estimate ranking respects result, database, cohort, stratum and concept identity", {
  skip_if_not_installed("omopgenerics", "1.4.1")
  # Each section contains the same two concept labels with different IDs.
  rows <- dplyr::tibble(
    result_id = c(1L, 1L, 1L, 1L, 2L),
    cdm_name = c("SIDIAP", "IPCI", "SIDIAP", "SIDIAP", "SIDIAP"),
    group_name = "cohort_name", group_level = c("A", "A", "B", "A", "A"),
    strata_name = "sex", strata_level = c("Male", "Male", "Male", "Female", "Male"),
    variable_name = "Drug", variable_level = "prior year",
    estimate_name = "percentage", estimate_type = "percentage",
    additional_name = "concept_id"
  )
  result <- dplyr::bind_rows(
    dplyr::mutate(rows, additional_level = "101", estimate_value = c("5", "80", "60", "7", "90")),
    dplyr::mutate(rows, additional_level = "102", estimate_value = c("50", "2", "6", "70", "9"))
  ) |>
    omopgenerics::newSummarisedResult(
      settings = dplyr::tibble(result_id = 1:2, study = c("first", "second"))
    )
  ordered <- arrangeByEstimate(result, "percentage")
  expect_identical(ordered$estimate_value, c("50", "5", "80", "2", "60", "6", "70", "7", "90", "9"))
  expect_identical(ordered$additional_level, c("102", "101", "101", "102", "101", "102",
                                               "102", "101", "101", "102"))
  expect_identical(omopgenerics::settings(ordered), omopgenerics::settings(result))
})

test_that("a shared estimate name preserves decimal precision across numeric types", {
  skip_if_not_installed("omopgenerics", "1.4.1")
  result <- dplyr::tibble(
    result_id = 1L, cdm_name = "IPCI", group_name = "overall", group_level = "overall",
    strata_name = "overall", strata_level = "overall",
    variable_name = c("A", "B", "C"), variable_level = NA_character_,
    estimate_name = "median", estimate_type = c("integer", "numeric", "numeric"),
    estimate_value = c("5", "5.1", "5.9"),
    additional_name = "overall", additional_level = "overall"
  ) |>
    omopgenerics::newSummarisedResult()
  expect_identical(arrangeByEstimate(result, "median")$variable_name, c("C", "B", "A"))
  result$estimate_type <- "character"
  expect_error(arrangeByEstimate(result, "median"), "numeric")
})

test_that("ordering validates inputs and preserves empty results", {
  skip_if_not_installed("omopgenerics", "1.4.1")
  empty <- omopgenerics::emptySummarisedResult()
  expect_identical(arrangeSummarisedResult(empty, list(cdm_name = "IPCI")), empty)
  expect_identical(arrangeByEstimate(empty, "percentage"), empty)
  expect_error(arrangeSummarisedResult(data.frame(), list(cdm_name = "IPCI")), "summarised_result")
  expect_error(arrangeByEstimate(data.frame(), "count"), "summarised_result")
})
