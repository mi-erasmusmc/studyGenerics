# studyGenerics (development version)

* `filterConcepts()` selects concept sets by name using a regular expression (#57).
* `arrangeSummarisedResult()` orders databases, strata and variables using named lists of levels (#50, #54, #56).
* `arrangeByEstimate()` ranks rows within each database, group and stratum while keeping counts and percentages together (#55).
* `insertStructure()` generates `R/mergeResults.R` and instructions for archiving and merging partner study and diagnostics results (#180).

# studyGenerics 0.3.2

* `installCellar()` restores complete cellars directly from local archives without querying package repositories, including when the path contains spaces (#206).
* Windows tests verify that R 4.4 can load `SqlRender` with the restored project library's `rlang.dll` (#35).
* The package website now groups examples into six study workflows, including offline installation on Windows (#204).

# studyGenerics 0.3.1

* Cellar creation and verification now read metadata only for the packages they need (#164).
* Cellar downloads preserve Windows binary archives already in the destination directory.
* The cellar bootstrap can use a matching source checkout supplied through `STUDYGENERICS_SOURCE`.

* `packageCellar()` builds a Windows cellar with a standalone offline bootstrap (#183).
* Binary downloads use the selected mirror even in a vanilla R session.
* A complete cellar preserves pinned GitHub dependencies and includes renv.
* `installCellar()` restores and verifies locked versions and GitHub commits in the project library.

* `codelistByConcept()` creates a codelist entry for each included concept and applies exclusions across the set.
* `insertStructure()` now warns and creates the package when the study name lacks a DARWIN study number (#188).
* `asCohortCharacteristicsResult()` converts PatientProfiles summaries for cohort characteristics tables (#189).
* `adjustInGefCohort()` moves matching InGef outpatient cohort entries to the first day of their calendar quarter (#185).

# studyGenerics 0.3.0

* The `insertStructure()` example documents and checks the temporary study package.
* The offline cellar installation test now runs only outside CRAN checks.
* `insertStructure()` declares study dependencies for the developer to install.
* New studies include PostgreSQL instructions using `host = server`.
* `installCellar()` restores packages from the supplied cellar.
* The offline restore test checks the locked version in the requested library.

* `installCellar()` requires `project` and keeps renv settings local.
* Fixed GitHub installs in renv projects.
* `pullConceptsAtlas()` refreshes only the selected category folder.
* Updated study templates, PostgreSQL examples and `insertStudyFiles()` help.

# studyGenerics 0.2.0

* `insertStructure()` update. It accepts the location and study number as an argument to fillout documentation.

# studyGenerics 0.1.5

* Dependency on R >= 4.2.0 added to DESCRIPTION.

# studyGenerics 0.1.4

* `pullConceptsAtlas()` now integrates required functions from ROhdsiWebApi in order to submit to CRAN. 

# studyGenerics 0.1.3

* Initial CRAN release.

# studyGenerics 0.1.2

* `packageCellar()` documentation fixed and exported.

# studyGenerics 0.1.1

* `packageCellar()` now tries to find default `renv.lock` and `cellarDir` if parameters are missing. 

# studyGenerics 0.1.0

* Initial version.
