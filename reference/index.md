# Package index

## Create a study package

- [`insertStructure()`](https://mi-erasmusmc.github.io/studyGenerics/reference/insertStructure.md)
  : Set up study structure

## Prepare concept sets and cohorts

- [`pullConceptsAtlas()`](https://mi-erasmusmc.github.io/studyGenerics/reference/pullConceptsAtlas.md)
  : Download concept sets from ATLAS and save them in the package.
- [`filterConcepts()`](https://mi-erasmusmc.github.io/studyGenerics/reference/filterConcepts.md)
  : Filter concept sets by name
- [`codelistByConcept()`](https://mi-erasmusmc.github.io/studyGenerics/reference/codelistByConcept.md)
  : Create one codelist entry per included concept
- [`adjustInGefCohort()`](https://mi-erasmusmc.github.io/studyGenerics/reference/adjustInGefCohort.md)
  : Adjust InGef outpatient cohort start dates

## Install a study offline

- [`packageCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/packageCellar.md)
  :

  [`packageCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/packageCellar.md)
  saves files from a renv.lock file into a cellar folder

- [`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md)
  :

  [`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md)
  installs files already saved in a cellar

## Manage study execution

- [`assertCdmNames()`](https://mi-erasmusmc.github.io/studyGenerics/reference/assertCdmNames.md)
  :

  [`assertCdmNames()`](https://mi-erasmusmc.github.io/studyGenerics/reference/assertCdmNames.md)
  verifies whether data partner names are valid and displays an error if
  they are not.

- [`createResultsDir()`](https://mi-erasmusmc.github.io/studyGenerics/reference/createResultsDir.md)
  : Create directory for analysis results

- [`setLoggers()`](https://mi-erasmusmc.github.io/studyGenerics/reference/setLoggers.md)
  : Configure study loggers that write text files to the results
  directory

- [`zipStudyFiles()`](https://mi-erasmusmc.github.io/studyGenerics/reference/zipStudyFiles.md)
  :

  [`zipStudyFiles()`](https://mi-erasmusmc.github.io/studyGenerics/reference/zipStudyFiles.md)
  compresses study results

## Collect and present results

- [`unZipStudyFiles()`](https://mi-erasmusmc.github.io/studyGenerics/reference/unZipStudyFiles.md)
  : Unzip study result files

- [`arrangeCdmNames()`](https://mi-erasmusmc.github.io/studyGenerics/reference/arrangeCdmNames.md)
  :

  [`arrangeCdmNames()`](https://mi-erasmusmc.github.io/studyGenerics/reference/arrangeCdmNames.md)
  verifies whether data partners' acronyms are valid and returns a
  vector ordered alphabetically by country.

- [`arrangeSummarisedResult()`](https://mi-erasmusmc.github.io/studyGenerics/reference/arrangeSummarisedResult.md)
  [`arrangeByEstimate()`](https://mi-erasmusmc.github.io/studyGenerics/reference/arrangeSummarisedResult.md)
  : Order a summarised result for display

- [`updateColumnValues()`](https://mi-erasmusmc.github.io/studyGenerics/reference/updateColumnValues.md)
  : Update values in a summarised result

- [`asCohortCharacteristicsResult()`](https://mi-erasmusmc.github.io/studyGenerics/reference/asCohortCharacteristicsResult.md)
  : Convert a PatientProfiles summary for use in cohort characteristics
  tables

## Work with GitHub

- [`issueOpen()`](https://mi-erasmusmc.github.io/studyGenerics/reference/issueOpen.md)
  :

  [`issueOpen()`](https://mi-erasmusmc.github.io/studyGenerics/reference/issueOpen.md)
  is a wrapper for gh::gh() to quickly create an issue in the current
  GitHub repository.

- [`pullRequest()`](https://mi-erasmusmc.github.io/studyGenerics/reference/pullRequest.md)
  :

  [`pullRequest()`](https://mi-erasmusmc.github.io/studyGenerics/reference/pullRequest.md)
  is a wrapper for gh::gh() to quickly create a pull request to merge
  the current branch.

- [`devCheckout()`](https://mi-erasmusmc.github.io/studyGenerics/reference/devCheckout.md)
  :

  [`devCheckout()`](https://mi-erasmusmc.github.io/studyGenerics/reference/devCheckout.md)
  checks out the `develop` branch and pulls its latest changes.
