# studyGenerics 0.3.0

* `insertStructure()` now declares the study dependencies in DESCRIPTION for the study developer to install.
* New studies include PostgreSQL connection instructions that pass the server address through `host`.
* `installCellar()` now restores packages from the supplied cellar directory.
* The offline restore test now checks the locked package version in the requested library.

* `installCellar()` now requires the `project` argument.
* `installCellar()` now disables the renv cache only during installation.
* `installCellar()` now restores the previous renv path settings after installation.
* GitHub installation now finds dependencies such as `stringr` in the active renv project.
* `pullConceptsAtlas()` now replaces the whole category folder on refresh, including hidden files and empty subfolders.
* `pullConceptsAtlas()` now rejects category paths that point outside the output directory.
* The generated study instructions now show a PostgreSQL driver in the database connection example.
* The generated study instructions now show the results guidance as a paragraph.
* The generated `CodeToRun.R` now uses `db_name` for the study database name throughout the example.
* The generated database and CDM connection examples now indent their arguments consistently.
* The `insertStudyFiles()` help now documents `studyNumber` and the required project path.
* The README template and ATLAS name cleanup now use portable text escapes for special characters.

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
