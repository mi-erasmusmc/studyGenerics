#' Order a summarised result for display
#'
#' `arrangeSummarisedResult()` applies the supplied column orders from left to
#' right. Unlisted values sort last. Rows tied on all keys keep their input order.
#'
#' `arrangeByEstimate()` ranks variables within each result ID, database, group
#' and stratum. These sections keep their order of first appearance. All
#' estimates for the same variable, level and additional dimensions move
#' together, so counts stay with their percentages. Ties keep their order of
#' first appearance. Missing and suppressed estimates sort last in either direction.
#'
#' @param result A `summarised_result`.
#' @param order A named list of vectors giving the desired order of values in
#'   each column, for example `list(cdm_name = c("SIDIAP", "IPCI"))`.
#' @param estimate One numeric estimate name, for example `"percentage"` or `"count"`.
#' @param descending If `TRUE`, show the largest estimate first.
#' @return A `summarised_result` with the original rows and settings.
#' @examplesIf requireNamespace("PatientProfiles", quietly = TRUE)
#' result <- dplyr::tibble(subject_id = 1:3, drug = c("A", "B", "B")) |>
#'   PatientProfiles::summariseResult(variables = "drug", estimates = c("count", "percentage"))
#' arrangeSummarisedResult(result, order = list(variable_level = c("B", "A")))
#' arrangeByEstimate(result, estimate = "percentage")
#' @export
arrangeSummarisedResult <- function(result, order) {
  requireInstall("omopgenerics")
  omopgenerics::validateResultArgument(result)
  checkmate::assertList(order, names = "unique", min.len = 1L, types = c("character", "numeric"))
  checkmate::assertSubset(names(order), names(result))

  keys <- lapply(names(order), function(column) match(result[[column]], order[[column]]))
  dplyr::arrange(result, !!!keys)
}

#' @rdname arrangeSummarisedResult
#' @export
arrangeByEstimate <- function(result, estimate, descending = TRUE) {
  requireInstall("omopgenerics")
  omopgenerics::validateResultArgument(result)
  omopgenerics::assertCharacter(estimate, length = 1)
  omopgenerics::assertLogical(descending, length = 1)
  if (nrow(result) == 0L) return(result)

  selected <- result$estimate_name == estimate
  if (!any(selected)) {
    cli::cli_abort("Estimate {.val {estimate}} was not found in {.arg result}.")
  }
  numericTypes <- c("integer", "numeric", "percentage", "proportion")
  if (!all(result$estimate_type[selected] %in% numericTypes)) {
    cli::cli_abort("Estimate {.val {estimate}} must be numeric.")
  }

  # Number sections and displayed rows in the order they first occur.
  index <- dplyr::as_tibble(result) |>
    dplyr::mutate(
      section = dplyr::cur_group_id(),
      .by = c("result_id", "cdm_name", "group_name", "group_level", "strata_name", "strata_level")
    ) |>
    dplyr::mutate(
      item = dplyr::cur_group_id(),
      .by = c("section", "variable_name", "variable_level", "additional_name", "additional_level")
    )
  if (anyDuplicated(index$item[selected])) {
    cli::cli_abort("Expected one {.val {estimate}} estimate per displayed row.")
  }

  # A single estimate name can cover both integer and decimal values.
  scores <- as.numeric(dplyr::na_if(result$estimate_value[selected], "-"))
  key <- scores[match(index$item, index$item[selected])]
  if (descending) key <- dplyr::desc(key)
  dplyr::arrange(result, index$section, key, index$item)
}
