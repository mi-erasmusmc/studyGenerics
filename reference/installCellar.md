# `installCellar()` installs files already saved in a cellar

Restores the packages saved by
[`packageCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/packageCellar.md)
without internet access. On a machine without studyGenerics, first run
`bootstrap/INSTALL.R` from the cellar to install it.

## Usage

``` r
installCellar(path, project, library = renv::paths$library(project = project), lockfile)
```

## Arguments

- path:

  Character string giving the cellar path. This must be supplied
  explicitly.

- project:

  Character string giving the project path. This must be supplied
  explicitly.

- library:

  Destination library. Defaults to the project's renv library.

- lockfile:

  Character string giving the lockfile path. If omitted, defaults to
  `cellar.lock` in the cellar when present (the versions saved by
  [`packageCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/packageCellar.md)),
  otherwise `renv.lock` at the base level of `project`.

## Value

Invisible

## Examples

``` r

if (FALSE) { # \dontrun{
project <- file.path(tempdir(), "project")
installCellar(
  path = file.path(tempdir(), "cellar"),
  project = project
)
} # }
```
