# Set up study structure

Creates the standard structure required for a new OMOP study package. It
creates folders, R scripts, tests and documentation and declares the
standard DARWIN EU®/OHDSI dependencies in the study package DESCRIPTION.
The study developer can then install the dependencies and create a
lockfile. The generated `README.Rmd` explains where to store partner ZIP
files and how to use `mergeStudy()` and `mergeDiagnostics()` in
`R/mergeResults.R`.

## Usage

``` r
insertStructure(studyName, path, n_obj = 3)
```

## Arguments

- studyName:

  Character string identifying the study, for example `"P1-C1-001"`.
  Hyphens, spaces and slashes are removed to create the package name.
  Names without a DARWIN study number are accepted with a warning.

- path:

  Character string identifying an existing study folder in which the
  package will be created.

- n_obj:

  Number of study objectives, default `n_obj = 3`.

## Value

No return value.

## Examples

``` r
if (FALSE) { # \dontrun{

# Create the package in an existing study folder
study_path <- file.path(tempdir(), "P1-C1-001")
dir.create(study_path)
studyGenerics::insertStructure(
  studyName = "P1-C1-001",
  path = study_path
)

# - Initialize NAMESPACE
devtools::document(pkg = study_path)

# - Check package is valid
devtools::check(pkg = study_path)
} # }
```
