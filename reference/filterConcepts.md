# Filter concept sets by name

Select whole concept sets before or after expanding them into a
codelist. Matching uses the set names and leaves the contents of each
set unchanged.

## Usage

``` r
filterConcepts(codelist, pattern)
```

## Arguments

- codelist:

  A named list, including an `omopgenerics` codelist or concept set
  expression.

- pattern:

  A single non-empty regular expression passed to
  [`stringr::str_detect()`](https://stringr.tidyverse.org/reference/str_detect.html).
  Matching is case-sensitive by default.

## Value

The matching entries in their original order, with the same class as
`codelist`. If no names match, the result has length zero.

## Examples

``` r
sets <- list(
  bladder_cancer_surgery = c(1L, 2L),
  bladder_cancer_chemotherapy = 3L,
  breast_cancer_surgery = 4L
)
filterConcepts(sets, "bladder")
#> $bladder_cancer_surgery
#> [1] 1 2
#> 
#> $bladder_cancer_chemotherapy
#> [1] 3
#> 
filterConcepts(sets, "_surgery$")
#> $bladder_cancer_surgery
#> [1] 1 2
#> 
#> $breast_cancer_surgery
#> [1] 4
#> 
```
