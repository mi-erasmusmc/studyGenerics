#' Adjust InGef outpatient cohort start dates
#'
#' InGef records outpatient diagnoses and procedures as observations of
#' "History of event within 3 months" (concept 1340222). An entry matches when
#' the person and date match the cohort entry and the observation's
#' `value_as_concept_id` belongs to that cohort definition's codelist.
#' The new start date is the first day of the same calendar quarter.
#'
#' @param cdm An OMOP CDM reference containing the observation and cohort tables.
#' @param cohortTableName Name of a generated cohort table with its concept
#'   IDs in the `cohort_codelist` attribute.
#'
#' @return The CDM reference with the named cohort table updated in place.
#'   Unmatched entries retain their dates. All end dates and extra columns
#'   are preserved, and the adjustment is recorded in cohort attrition.
#' @importFrom rlang .data :=
#' @export
adjustInGefCohort <- function(cdm, cohortTableName) {
  requireInstall("omopgenerics")
  requireInstall("lubridate")
  checkmate::assertString(cohortTableName)
  omopgenerics::validateCdmArgument(cdm, requiredTables = c("observation", cohortTableName))
  cohort <- cdm[[cohortTableName]]
  omopgenerics::validateCohortArgument(cohort)
  if (omopgenerics::isTableEmpty(attr(cohort, "cohort_set"))) {
    return(cdm)
  }

  concepts <- attr(cohort, "cohort_codelist") |>
    dplyr::distinct(.data$cohort_definition_id, .data$concept_id)
  # Keep the joined date separate from any study-specific columns.
  dateColumn <- utils::tail(make.unique(c(colnames(cohort), "quarter_start"), sep = "_"), 1L)
  outpatient <- cdm$observation |>
    dplyr::filter(.data$observation_concept_id == 1340222L) |>
    dplyr::inner_join(
      concepts, by = c("value_as_concept_id" = "concept_id"),
      na_matches = "never", relationship = "many-to-many"
    ) |>
    dplyr::distinct(.data$cohort_definition_id, .data$person_id, .data$observation_date) |>
    # Build an ISO date using year and month operations available on SQL backends.
    dplyr::mutate(
      !!dateColumn := as.Date(paste0(
        as.character(lubridate::year(.data$observation_date)),
        dplyr::case_when(
          lubridate::month(.data$observation_date) <= 3L ~ "-01-01",
          lubridate::month(.data$observation_date) <= 6L ~ "-04-01",
          lubridate::month(.data$observation_date) <= 9L ~ "-07-01",
          TRUE ~ "-10-01"
        )
      ))
    )

  cdm[[cohortTableName]] <- cohort |>
    dplyr::left_join(outpatient, by = c(
      "cohort_definition_id", "subject_id" = "person_id", "cohort_start_date" = "observation_date"
    )) |>
    dplyr::mutate(cohort_start_date = dplyr::coalesce(.data[[dateColumn]], .data$cohort_start_date)) |>
    dplyr::select(-dplyr::all_of(dateColumn)) |>
    dplyr::compute(name = cohortTableName, temporary = FALSE) |>
    omopgenerics::recordCohortAttrition("Adjust outpatient cohort start dates")
  return(cdm)
}
