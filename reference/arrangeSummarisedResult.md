# Order a summarised result for display

`arrangeSummarisedResult()` applies the supplied column orders from left
to right. Unlisted values sort last. Rows tied on all keys keep their
input order.

## Usage

``` r
arrangeSummarisedResult(result, order)

arrangeByEstimate(result, estimate, descending = TRUE)
```

## Arguments

- result:

  A `summarised_result`.

- order:

  A named list of vectors giving the desired order of values in each
  column, for example `list(cdm_name = c("SIDIAP", "IPCI"))`.

- estimate:

  One numeric estimate name, for example `"percentage"` or `"count"`.

- descending:

  If `TRUE`, show the largest estimate first.

## Value

A `summarised_result` with the original rows and settings.

## Details

`arrangeByEstimate()` ranks variables within each result ID, database,
group and stratum. These sections keep their order of first appearance.
All estimates for the same variable, level and additional dimensions
move together, so counts stay with their percentages. Ties keep their
order of first appearance. Missing and suppressed estimates sort last in
either direction.

## Examples

``` r
result <- dplyr::tibble(subject_id = 1:3, drug = c("A", "B", "B")) |>
  PatientProfiles::summariseResult(variables = "drug", estimates = c("count", "percentage"))
#> ℹ The following estimates will be calculated:
#> • drug: count, percentage
#> → Start summary of data, at 2026-12-17 22:54:49.501193
#> ✔ Summary finished, at 2026-12-17 22:54:49.566215
arrangeSummarisedResult(result, order = list(variable_level = c("B", "A")))
#> # A tibble: 6 × 13
#>   result_id cdm_name group_name group_level strata_name strata_level
#>       <int> <chr>    <chr>      <chr>       <chr>       <chr>       
#> 1         1 unknown  overall    overall     overall     overall     
#> 2         1 unknown  overall    overall     overall     overall     
#> 3         1 unknown  overall    overall     overall     overall     
#> 4         1 unknown  overall    overall     overall     overall     
#> 5         1 unknown  overall    overall     overall     overall     
#> 6         1 unknown  overall    overall     overall     overall     
#> # ℹ 7 more variables: variable_name <chr>, variable_level <chr>,
#> #   estimate_name <chr>, estimate_type <chr>, estimate_value <chr>,
#> #   additional_name <chr>, additional_level <chr>
arrangeByEstimate(result, estimate = "percentage")
#> # A tibble: 6 × 13
#>   result_id cdm_name group_name group_level strata_name strata_level
#>       <int> <chr>    <chr>      <chr>       <chr>       <chr>       
#> 1         1 unknown  overall    overall     overall     overall     
#> 2         1 unknown  overall    overall     overall     overall     
#> 3         1 unknown  overall    overall     overall     overall     
#> 4         1 unknown  overall    overall     overall     overall     
#> 5         1 unknown  overall    overall     overall     overall     
#> 6         1 unknown  overall    overall     overall     overall     
#> # ℹ 7 more variables: variable_name <chr>, variable_level <chr>,
#> #   estimate_name <chr>, estimate_type <chr>, estimate_value <chr>,
#> #   additional_name <chr>, additional_level <chr>
```
