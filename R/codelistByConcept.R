#' Create one codelist entry per included concept
#'
#' @param cdm An OMOP CDM reference containing the concept vocabulary and,
#'   for descendant expansion, the concept ancestor table.
#' @param conceptSet A single set in an `omopgenerics` concept set expression,
#'   for example `sets["conditions"]` after importing ATLAS JSON files with
#'   [omopgenerics::importConceptSetExpression()].
#'
#' @return An `omopgenerics` codelist named by vocabulary concept name.
#'   Distinct included IDs with the same name have their IDs appended in
#'   brackets. Each entry contains the source ID and any requested descendants,
#'   after applying all exclusions in the set. Fully excluded entries are
#'   retained as empty integer vectors. Missing source IDs are skipped with a
#'   warning. Expressions with the mapped flag set raise an error.
#' @examplesIf requireNamespace("CodelistGenerator", quietly = TRUE)
#' cdm <- CodelistGenerator::mockVocabRef()
#' sets <- omopgenerics::newConceptSetExpression(list(
#'   conditions = dplyr::tibble(concept_id = c(1L, 3L), descendants = TRUE)
#' ))
#' codelistByConcept(cdm, sets)
#' @importFrom rlang .data
#' @export
codelistByConcept <- function(cdm, conceptSet) {
  requireInstall("CodelistGenerator")
  checkmate::assertClass(conceptSet, "concept_set_expression")
  if (length(conceptSet) != 1L) {
    cli::cli_abort("Supply exactly one concept set in {.arg conceptSet}.")
  }
  rows <- conceptSet[[1]]
  if (any(rows$mapped)) {
    cli::cli_abort("Mapped concepts are unsupported in {.arg conceptSet}.")
  }
  omopgenerics::validateCdmArgument(cdm, requiredTables = "concept")
  ids <- unique(rows$concept_id)
  vocabulary <- cdm$concept |>
    dplyr::filter(.data$concept_id %in% !!ids) |>
    dplyr::select("concept_id", "concept_name") |>
    dplyr::collect()
  missingIds <- setdiff(ids, vocabulary$concept_id)
  if (length(missingIds)) {
    cli::cli_warn("Skipping concept IDs missing from the vocabulary: {.val {missingIds}}.")
  }
  rows <- rows[rows$concept_id %in% vocabulary$concept_id, ]
  includedIds <- unique(rows$concept_id[!rows$excluded])
  if (!length(includedIds)) {
    return(omopgenerics::emptyCodelist())
  }

  # Expand all included concepts and the shared exclusion list in one call.
  excludedIds <- unique(rows$concept_id[rows$excluded])
  groups <- ifelse(rows$excluded, "excluded", as.character(rows$concept_id))
  rows$excluded <- FALSE
  expanded <- split(rows, groups) |>
    omopgenerics::newConceptSetExpression() |>
    CodelistGenerator::asCodelist(cdm = cdm)
  excludedIds <- union(excludedIds, expanded[["excluded"]])
  codes <- lapply(includedIds, function(id) {
    setdiff(c(id, expanded[[as.character(id)]]), excludedIds)
  })

  labels <- vocabulary$concept_name[match(includedIds, vocabulary$concept_id)]
  repeated <- duplicated(labels) | duplicated(labels, fromLast = TRUE)
  labels[repeated] <- paste0(labels[repeated], " [", includedIds[repeated], "]")
  names(codes) <- make.unique(labels)
  omopgenerics::newCodelist(codes)
}
