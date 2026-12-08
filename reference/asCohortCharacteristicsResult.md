# Convert a PatientProfiles summary for use in cohort characteristics tables

Convert a PatientProfiles summary for use in cohort characteristics
tables

## Usage

``` r
asCohortCharacteristicsResult(result, group = NULL)
```

## Arguments

- result:

  A `summarised_result` from
  [`PatientProfiles::summariseResult()`](https://darwin-eu.github.io/PatientProfiles/reference/summariseResult.html),
  or several such results combined with
  [`omopgenerics::bind()`](https://darwin-eu.github.io/omopgenerics/reference/bind.html).

- group:

  Optional group setting, for example `"cohort_name"`. Use it after
  editing the row grouping. It must match the group dimensions in the
  rows of each result ID. The default keeps the existing setting.

## Value

A `summarised_result` with type `summarise_characteristics` and the
installed CohortCharacteristics version. Results with identical
converted settings share an ID. Exact duplicates collapse to one row,
and conflicting estimates raise an error. Empty input returns an empty
summarised result.

## Examples

``` r
dplyr::tibble(subject_id = 1:3, cohort_name = c("A", "A", "B"), age = c(50, 60, 40)) |>
  PatientProfiles::summariseResult(group = "cohort_name", variables = "age", estimates = "mean") |>
  asCohortCharacteristicsResult()
#> ℹ The following estimates will be calculated:
#> • age: mean
#> → Start summary of data, at 2026-12-08 01:07:06.345102
#> ✔ Summary finished, at 2026-12-08 01:07:06.445647
#> # A tibble: 6 × 13
#>   result_id cdm_name group_name  group_level strata_name strata_level
#>       <int> <chr>    <chr>       <chr>       <chr>       <chr>       
#> 1         1 unknown  cohort_name A           overall     overall     
#> 2         1 unknown  cohort_name B           overall     overall     
#> 3         1 unknown  cohort_name A           overall     overall     
#> 4         1 unknown  cohort_name B           overall     overall     
#> 5         1 unknown  cohort_name A           overall     overall     
#> 6         1 unknown  cohort_name B           overall     overall     
#> # ℹ 7 more variables: variable_name <chr>, variable_level <chr>,
#> #   estimate_name <chr>, estimate_type <chr>, estimate_value <chr>,
#> #   additional_name <chr>, additional_level <chr>
```
