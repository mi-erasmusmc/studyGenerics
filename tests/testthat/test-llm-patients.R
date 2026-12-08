# Run once to regenerate the saved patients from the package root.
# generator <- PatientGenerator::patientChat$new(model = "gpt-5.4-mini")
# generator$prompt("
#   Create two synthetic OMOP CDM 5.4 patients with person_id 1 and 2.
#   Both were born in 1970. Use 0 for unknown gender, race and ethnicity.
#   Both are observed from 2023-01-01 through 2024-12-31.
#   Use type concept 32810 (claim) for observation periods and events.
#   Populate only person, observation_period, observation and condition_occurrence.
#   Give each record its own primary key. Use these exact events and ISO dates.
#
#   Patient 1 has History of event within 3 months (observation_concept_id
#   1340222) with value_as_concept_id 201826 on 2024-03-31, 2024-06-30,
#   2024-09-30 and 2024-12-31. Record the June observation twice.
#   Patient 1 also has condition_concept_id 320128 on 2024-06-30.
#
#   Patient 2 has condition_concept_id 201826 on 2024-03-31, 2024-06-30
#   and 2024-09-30. This patient's only observations are:
#   2024-06-30: observation_concept_id 1340222, value_as_concept_id 316139.
#   2024-09-30: observation_concept_id 0, value_as_concept_id 201826.
#   2024-10-01: observation_concept_id 1340222, value_as_concept_id 201826.
#   All condition end dates equal their start dates.")
# generator$save("ingef_outpatient", path = "tests/testthat/testCases")

test_that("the saved InGef patients have the observations and diagnoses in the prompt", {
  patients <- jsonlite::read_json(
    test_path("testCases", "ingef_outpatient.json"), simplifyVector = TRUE
  )

  patients$observation |>
    dplyr::select(person_id, observation_date, observation_concept_id, value_as_concept_id) |>
    dplyr::arrange(person_id, observation_date) |>
    expect_equal(data.frame(
      person_id = c(1L, 1L, 1L, 1L, 1L, 2L, 2L, 2L),
      observation_date = c("2024-03-31", "2024-06-30", "2024-06-30", "2024-09-30",
                           "2024-12-31", "2024-06-30", "2024-09-30", "2024-10-01"),
      observation_concept_id = c(rep(1340222L, 6), 0L, 1340222L),
      value_as_concept_id = c(rep(201826L, 5), 316139L, 201826L, 201826L)
    ))

  patients$condition_occurrence |>
    dplyr::select(person_id, condition_start_date, condition_end_date, condition_concept_id) |>
    dplyr::arrange(person_id, condition_start_date) |>
    expect_equal(data.frame(
      person_id = c(1L, 2L, 2L, 2L),
      condition_start_date = c("2024-06-30", "2024-03-31", "2024-06-30", "2024-09-30"),
      condition_end_date = c("2024-06-30", "2024-03-31", "2024-06-30", "2024-09-30"),
      condition_concept_id = c(320128L, rep(201826L, 3))
    ))
})

test_that("generated patients match the cohort characteristics scenario", {
  # Regenerate once from tests/testthat, then rerun the expectations below.
  # generator <- PatientGenerator::patientChat$new(model = "gpt-5.4")
  # generator$prompt(
  #   "Create exactly three synthetic OMOP CDM 5.4 persons.
  #    Person 1 is female (gender_concept_id 8532) and was born in 1970.
  #    Person 2 is female (8532) and was born in 1960.
  #    Person 3 is male (8507) and was born in 1980.
  #    Use person_id 1, 2, and 3 respectively. Populate only the person table.
  #    Use 0 for race_concept_id and ethnicity_concept_id for every person.
  #    On 2020-12-31 the two women (cohort A) are 50 and 60 years old,
  #    and the man (cohort B) is 40 years old."
  # )
  # generator$save(name = "cohort_characteristics", path = "testCases")

  patients <- jsonlite::read_json(
    test_path("testCases", "cohort_characteristics.json"), simplifyVector = TRUE
  )
  patients$person |>
    dplyr::arrange(person_id) |>
    dplyr::select(person_id, year_of_birth, gender_concept_id) |>
    dplyr::as_tibble() |>
    expect_equal(dplyr::tibble(
      person_id = 1:3,
      year_of_birth = c(1970L, 1960L, 1980L),
      gender_concept_id = c(8532L, 8532L, 8507L)
    ))
})
