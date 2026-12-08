# Adjust InGef outpatient cohort start dates

InGef records outpatient diagnoses and procedures as observations of
"History of event within 3 months" (concept 1340222). An entry matches
when the person and date match the cohort entry and the observation's
`value_as_concept_id` belongs to that cohort definition's codelist. The
new start date is the first day of the same calendar quarter.

## Usage

``` r
adjustInGefCohort(cdm, cohortTableName)
```

## Arguments

- cdm:

  An OMOP CDM reference containing the observation and cohort tables.

- cohortTableName:

  Name of a generated cohort table with its concept IDs in the
  `cohort_codelist` attribute.

## Value

The CDM reference with the named cohort table updated in place.
Unmatched entries retain their dates. All end dates and extra columns
are preserved, and the adjustment is recorded in cohort attrition.
