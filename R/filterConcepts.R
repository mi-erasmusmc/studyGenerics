#' Filter concept sets by name
#'
#' Select whole concept sets before or after expanding them into a codelist.
#' Matching uses the set names and leaves the contents of each set unchanged.
#'
#' @param codelist A named list, including an `omopgenerics` codelist or
#'   concept set expression.
#' @param pattern A single non-empty regular expression passed to
#'   [stringr::str_detect()]. Matching is case-sensitive by default.
#'
#' @return The matching entries in their original order, with the same class
#'   as `codelist`. If no names match, the result has length zero.
#' @examples
#' sets <- list(
#'   bladder_cancer_surgery = c(1L, 2L),
#'   bladder_cancer_chemotherapy = 3L,
#'   breast_cancer_surgery = 4L
#' )
#' filterConcepts(sets, "bladder")
#' filterConcepts(sets, "_surgery$")
#' @export
filterConcepts <- function(codelist, pattern) {
  checkmate::assertList(codelist, names = "named")
  checkmate::assertString(pattern, min.chars = 1)

  index <- stringr::str_detect(names(codelist), pattern)
  codelist[index]
}
