#' Convert a PatientProfiles summary for use in cohort characteristics tables
#'
#' @param result A `summarised_result` from [PatientProfiles::summariseResult()],
#'   or several such results combined with [omopgenerics::bind()].
#' @param group Optional group setting, for example `"cohort_name"`. Use it
#'   after editing the row grouping. It must match the group dimensions in the
#'   rows of each result ID. The default keeps the existing setting.
#' @return A `summarised_result` with type `summarise_characteristics` and
#'   the installed CohortCharacteristics version. Results with identical
#'   converted settings share an ID. Exact duplicates collapse to one row,
#'   and conflicting estimates raise an error. Empty input returns an empty
#'   summarised result.
#' @examplesIf requireNamespace("PatientProfiles", quietly = TRUE) && requireNamespace("CohortCharacteristics", quietly = TRUE)
#' dplyr::tibble(subject_id = 1:3, cohort_name = c("A", "A", "B"), age = c(50, 60, 40)) |>
#'   PatientProfiles::summariseResult(group = "cohort_name", variables = "age", estimates = "mean") |>
#'   asCohortCharacteristicsResult()
#' @export
asCohortCharacteristicsResult <- function(result, group = NULL) {
  if (!rlang::is_installed("omopgenerics", version = "1.4.1")) {
    cli::cli_abort("Install omopgenerics 1.4.1 or later to convert PatientProfiles summaries.")
  }
  requireInstall("CohortCharacteristics")
  result <- omopgenerics::validateResultArgument(result)
  omopgenerics::assertCharacter(group, length = 1, null = TRUE)
  if (nrow(result) == 0L) {
    return(omopgenerics::emptySummarisedResult())
  }

  settings <- omopgenerics::settings(result) |>
    dplyr::semi_join(result, by = "result_id")
  supported <- settings$package_name %in% "PatientProfiles" &
    settings$result_type %in% "summarise_table"
  if (!all(supported)) {
    cli::cli_abort(c(
      "Unsupported result_id {.val {settings$result_id[!supported]}}.",
      "i" = "Select results from PatientProfiles with result_type 'summarise_table'."
    ))
  }

  settings$package_name <- "CohortCharacteristics"
  settings$package_version <- as.character(utils::packageVersion("CohortCharacteristics"))
  settings$result_type <- "summarise_characteristics"
  if (!is.null(group)) {
    # The constructor derives the group setting from the rows when it is omitted.
    settings$group <- NULL
  }

  rows <- split(dplyr::as_tibble(result), result$result_id)
  converted <- lapply(seq_len(nrow(settings)), function(i) {
    id <- settings$result_id[[i]]
    part <- omopgenerics::newSummarisedResult(
      rows[[as.character(id)]], settings = settings[i, ], .softValidation = FALSE
    )
    if (!is.null(group) && group != omopgenerics::settings(part)$group) {
      cli::cli_abort("The group {.val {group}} does not match the rows for result_id {id}.")
    }
    part
  })
  do.call(omopgenerics::bind, c(converted, list(.softValidation = FALSE)))
}
