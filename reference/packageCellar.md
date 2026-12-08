# `packageCellar()` saves files from a renv.lock file into a cellar folder

Saves the packages of a lockfile into a cellar that can be copied to a
Windows machine without internet access and restored there with
[`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md).
The cellar can be created on any operating system.

## Usage

``` r
packageCellar(
  path,
  project,
  lockfile,
  type = "complete",
  targetR = NULL,
  repos = "https://cloud.r-project.org"
)
```

## Arguments

- path:

  Character string giving the cellar path. This must be supplied
  explicitly.

- project:

  Character string giving the project path. If omitted, defaults to
  [`usethis::proj_get()`](https://usethis.r-lib.org/reference/proj_utils.html).

- lockfile:

  Character string giving the lockfile path. If omitted, defaults to
  `renv.lock` at the project base level provided by
  [`usethis::proj_get()`](https://usethis.r-lib.org/reference/proj_utils.html).

- type:

  Character string specifying whether to download all packages
  (`"complete"`) or only packages from GitHub (`"github"`).

- targetR:

  R version (`"major.minor"`, e.g. `"4.4"`) of the Windows machine the
  cellar is for. If omitted, defaults to the current R version.

- repos:

  Character string giving the CRAN mirror to download from.

## Value

Invisible

## Details

CRAN packages are saved as Windows binaries, taken from the index built
for `targetR` (e.g. `bin/windows/contrib/4.4`), so no build tools are
needed on the target machine. Those versions can differ from
`renv.lock`, so the versions actually saved are written to
`cellar.lock`, which
[`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md)
restores from. Packages without a Windows binary for `targetR` are saved
as the exact lockfile version in source form (compiled code then needs
Rtools on the target). GitHub packages are saved as source at the commit
recorded in the lockfile.

The cellar also gets a `bootstrap/` folder with studyGenerics and its
dependencies, and an `INSTALL.R` script that installs them with base R
only, so studyGenerics is available offline to run
[`installCellar()`](https://mi-erasmusmc.github.io/studyGenerics/reference/installCellar.md).
A `cellar.json` file records the target.

## Examples

``` r

if (FALSE) { # \dontrun{
# Every package in renv.lock, for Windows with the current R version
packageCellar(path = file.path(tempdir(), "cellar"))

# For a Windows machine running R 4.4
packageCellar(
  path = file.path(tempdir(), "cellar"),
  targetR = "4.4"
)
} # }
```
