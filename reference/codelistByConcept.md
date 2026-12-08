# Create one codelist entry per included concept

Create one codelist entry per included concept

## Usage

``` r
codelistByConcept(cdm, conceptSet)
```

## Arguments

- cdm:

  An OMOP CDM reference containing the concept vocabulary and, for
  descendant expansion, the concept ancestor table.

- conceptSet:

  A single set in an `omopgenerics` concept set expression, for example
  `sets["conditions"]` after importing ATLAS JSON files with
  [`omopgenerics::importConceptSetExpression()`](https://darwin-eu.github.io/omopgenerics/reference/importConceptSetExpression.html).

## Value

An `omopgenerics` codelist named by vocabulary concept name. Distinct
included IDs with the same name have their IDs appended in brackets.
Each entry contains the source ID and any requested descendants, after
applying all exclusions in the set. Fully excluded entries are retained
as empty integer vectors. Missing source IDs are skipped with a warning.
Expressions with the mapped flag set raise an error.

## Examples

``` r
cdm <- CodelistGenerator::mockVocabRef()
sets <- omopgenerics::newConceptSetExpression(list(
  conditions = dplyr::tibble(concept_id = c(1L, 3L), descendants = TRUE)
))
codelistByConcept(cdm, sets)
#> 
#> ── 2 codelists ─────────────────────────────────────────────────────────────────
#> 
#> - Arthritis (3 codes)
#> - Musculoskeletal disorder (5 codes)
```
