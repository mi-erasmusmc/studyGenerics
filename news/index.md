# Changelog

## studyGenerics 0.4.0

- [`filterConcepts()`](https://mi-erasmusmc.github.io/studyGenerics/reference/filterConcepts.md)
  selects concept sets by name using a regular expression
  ([\#57](https://github.com/mi-erasmusmc/studyGenerics/issues/57)).
- [`arrangeSummarisedResult()`](https://mi-erasmusmc.github.io/studyGenerics/reference/arrangeSummarisedResult.md)
  orders databases, strata and variables using named lists of levels
  ([\#50](https://github.com/mi-erasmusmc/studyGenerics/issues/50),
  [\#54](https://github.com/mi-erasmusmc/studyGenerics/issues/54),
  [\#56](https://github.com/mi-erasmusmc/studyGenerics/issues/56)).
- [`arrangeByEstimate()`](https://mi-erasmusmc.github.io/studyGenerics/reference/arrangeSummarisedResult.md)
  ranks rows within each database, group and stratum while keeping
  counts and percentages together
  ([\#55](https://github.com/mi-erasmusmc/studyGenerics/issues/55)).
- [`insertStructure()`](https://mi-erasmusmc.github.io/studyGenerics/reference/insertStructure.md)
  generates `R/mergeResults.R` and instructions for archiving and
  merging partner study and diagnostics results
  ([\#180](https://github.com/mi-erasmusmc/studyGenerics/issues/180)).

## studyGenerics 0.3.2

- [`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md)
  restores complete cellars directly from local archives without
  querying package repositories, including when the path contains spaces
  ([\#206](https://github.com/mi-erasmusmc/studyGenerics/issues/206)).
- Windows tests verify that R 4.4 can load `SqlRender` with the restored
  project library’s `rlang.dll`
  ([\#35](https://github.com/mi-erasmusmc/studyGenerics/issues/35)).
- The package website now groups examples into six study workflows,
  including offline installation on Windows
  ([\#204](https://github.com/mi-erasmusmc/studyGenerics/issues/204)).

## studyGenerics 0.3.1

- Cellar creation and verification now read metadata only for the
  packages they need
  ([\#164](https://github.com/mi-erasmusmc/studyGenerics/issues/164)).

- Cellar downloads preserve Windows binary archives already in the
  destination directory.

- The cellar bootstrap can use a matching source checkout supplied
  through `STUDYGENERICS_SOURCE`.

- [`packageCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/packageCellar.md)
  builds a Windows cellar with a standalone offline bootstrap
  ([\#183](https://github.com/mi-erasmusmc/studyGenerics/issues/183)).

- Binary downloads use the selected mirror even in a vanilla R session.

- A complete cellar preserves pinned GitHub dependencies and includes
  renv.

- [`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md)
  restores and verifies locked versions and GitHub commits in the
  project library.

- [`codelistByConcept()`](https://mi-erasmusmc.github.io/studyGenerics/reference/codelistByConcept.md)
  creates a codelist entry for each included concept and applies
  exclusions across the set.

- [`insertStructure()`](https://mi-erasmusmc.github.io/studyGenerics/reference/insertStructure.md)
  now warns and creates the package when the study name lacks a DARWIN
  study number
  ([\#188](https://github.com/mi-erasmusmc/studyGenerics/issues/188)).

- [`asCohortCharacteristicsResult()`](https://mi-erasmusmc.github.io/studyGenerics/reference/asCohortCharacteristicsResult.md)
  converts PatientProfiles summaries for cohort characteristics tables
  ([\#189](https://github.com/mi-erasmusmc/studyGenerics/issues/189)).

- [`adjustInGefCohort()`](https://mi-erasmusmc.github.io/studyGenerics/reference/adjustInGefCohort.md)
  moves matching InGef outpatient cohort entries to the first day of
  their calendar quarter
  ([\#185](https://github.com/mi-erasmusmc/studyGenerics/issues/185)).

## studyGenerics 0.3.0

- The
  [`insertStructure()`](https://mi-erasmusmc.github.io/studyGenerics/reference/insertStructure.md)
  example documents and checks the temporary study package.

- The offline cellar installation test now runs only outside CRAN
  checks.

- [`insertStructure()`](https://mi-erasmusmc.github.io/studyGenerics/reference/insertStructure.md)
  declares study dependencies for the developer to install.

- New studies include PostgreSQL instructions using `host = server`.

- [`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md)
  restores packages from the supplied cellar.

- The offline restore test checks the locked version in the requested
  library.

- [`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md)
  requires `project` and keeps renv settings local.

- Fixed GitHub installs in renv projects.

- [`pullConceptsAtlas()`](https://mi-erasmusmc.github.io/studyGenerics/reference/pullConceptsAtlas.md)
  refreshes only the selected category folder.

- Updated study templates, PostgreSQL examples and
  [`insertStudyFiles()`](https://mi-erasmusmc.github.io/studyGenerics/reference/insertStudyFiles.md)
  help.

## studyGenerics 0.2.0

- [`insertStructure()`](https://mi-erasmusmc.github.io/studyGenerics/reference/insertStructure.md)
  update. It accepts the location and study number as an argument to
  fillout documentation.

## studyGenerics 0.1.5

- Dependency on R \>= 4.2.0 added to DESCRIPTION.

## studyGenerics 0.1.4

- [`pullConceptsAtlas()`](https://mi-erasmusmc.github.io/studyGenerics/reference/pullConceptsAtlas.md)
  now integrates required functions from ROhdsiWebApi in order to submit
  to CRAN.

## studyGenerics 0.1.3

- Initial CRAN release.

## studyGenerics 0.1.2

- [`packageCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/packageCellar.md)
  documentation fixed and exported.

## studyGenerics 0.1.1

- [`packageCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/packageCellar.md)
  now tries to find default `renv.lock` and `cellarDir` if parameters
  are missing.

## studyGenerics 0.1.0

- Initial version.
