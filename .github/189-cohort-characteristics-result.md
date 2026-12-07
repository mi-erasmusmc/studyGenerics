# Convert PatientProfiles summaries for CohortCharacteristics tables

Export `asCohortCharacteristicsResult(result, group = NULL)` from studyGenerics. A study author could calculate custom characteristics with `PatientProfiles::summariseResult()` and pass those estimates directly to `CohortCharacteristics::tableCharacteristics()`. The conversion operates on the aggregated result and requires no CDM connection. [Issue #189](https://github.com/mi-erasmusmc/studyGenerics/issues/189)

## Proposed use

Given an `analysisTable` with `subject_id`, `cohort_name`, and `age`, the proposed call is

```r
analysisTable |>
  PatientProfiles::summariseResult(
    group = "cohort_name", variables = "age", estimates = "mean"
  ) |>
  studyGenerics::asCohortCharacteristicsResult() |>
  CohortCharacteristics::tableCharacteristics(type = "tibble")
```

The two `group` arguments serve different purposes. Supply `group = "cohort_name"` to `summariseResult()` to calculate estimates for each cohort. The converter's optional `group` argument is for studies that already edited the row grouping and need to bring the settings into agreement. An overall summary can use `tableCharacteristics(header = "cdm_name")`. [Table headers](https://darwin-eu.github.io/CohortCharacteristics/reference/tableCharacteristics.html)

## Conversion rules

| Case | Proposed behaviour |
| --- | --- |
| Input | Accept an `omopgenerics` `summarised_result`, including several PatientProfiles summaries bound together. Validate the IDs represented in the rows. If any have a source other than `PatientProfiles` / `summarise_table`, report those IDs so the caller can select the intended results with `filterSettings()`. Drop settings left behind by row filtering. A zero-row input returns `emptySummarisedResult()`. |
| Target settings | Set `result_type` to `summarise_characteristics`, `package_name` to `CohortCharacteristics`, and `package_version` to its installed version, as in #189. This version identifies the target table format. PatientProfiles computed the estimates. Carry over settings such as `min_cell_count`, weights, and study-specific fields. |
| Group | `NULL` keeps the existing group setting. A supplied string such as `"cohort_name"` updates the setting for each selected ID and must agree with the dimensions encoded in that ID's `group_name` rows. Report a mismatch. The cohort labels come from `group_level`. |
| Several result IDs | Assign one output ID per distinct set of converted settings, comparing every field except `result_id`. For example, two databases with identical settings can share an ID because the rows retain `cdm_name`. Results with different suppression thresholds keep separate IDs. |
| Estimate rows | Preserve the row dimensions, variable labels, estimate types, values, and suppression markers. After remapping IDs, keep one copy of an exact duplicate. If the same row key (all columns except `estimate_value`) has different values, stop. Choosing either value could change the reported result. |

## Implementation and acceptance checks

1. Use `omopgenerics::validateResultArgument()` and `settings()` on the input. Rebuild each retained ID with `newSummarisedResult()` using its converted settings, then use `omopgenerics::bind()` with strict validation to reconcile IDs and detect conflicts. This replaces the hand-written ID joins and the unused conflict query in #189. Keep `omopgenerics` and `CohortCharacteristics` as optional runtime dependencies, checked through `requireInstall()`. PatientProfiles is needed for the integration test.
2. Exercise the public pipeline above. Two subjects aged 50 and 60 in cohort A and one aged 40 in cohort B should give counts of 2 and 1 and means of 55 and 40. Check the values and cohort headers in the rendered tibble. Also render an overall-only summary and exercise the explicit group override after a row-level relabel.
3. Cover a bound result with equal and unequal converted settings, a repeated row, a conflicting value, a suppressed count, a filtered-out ID, an empty input, and an unrelated result type. Assert that every output ID resolves to exactly one settings row and compare estimate columns before and after conversion. [Summarised result structure](https://darwin-eu.github.io/omopgenerics/articles/summarised_result.html)

The grouped and overall examples were checked by setting the target metadata directly with PatientProfiles 1.6.1, omopgenerics 1.4.2, and CohortCharacteristics 1.1.3. All 13 result columns matched their inputs, and both tibbles rendered. The proposed helper and multi-ID tests are pending implementation.
