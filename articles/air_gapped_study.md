# Installing and Running a Study on an Air-Gapped Machine

A **cellar** is a folder of R packages and an installer that you can
take to a Windows machine without internet access. You can prepare it on
any operating system. If you already have the study and its cellar,
start at step 2.

## 1. Build the cellar online

Start R outside the study project. Install the latest version of
`studyGenerics` from GitHub and the tools needed to validate the
lockfile.

``` r

install.packages(c("remotes", "renv", "jsonvalidate"))
remotes::install_github("mi-erasmusmc/studyGenerics")
```

Set `project` to the study folder containing `renv.lock` and `path` to a
new folder for the cellar. Match `targetR` to the R version on the
**offline machine**. For example, use `"4.4"` for R 4.4.1.

``` r

studyGenerics::packageCellar(
  path = "C:/offline/cellar",
  project = "C:/offline/study",
  targetR = "4.4"
)
```

Check the download summary. Windows binaries can differ from the
versions in `renv.lock`. The file `cellar.lock` records the versions to
install and keeps the GitHub commits pinned by the study. The installer
uses its own copy of `studyGenerics`, separate from the study’s
packages.

Check that the versions in `cellar.lock` meet the study’s requirements
before transferring the files. For example, if you use
[`asCohortCharacteristicsResult()`](https://mi-erasmusmc.github.io/studyGenerics/reference/asCohortCharacteristicsResult.md),
you need `omopgenerics` 1.4.1 or later.

## 2. Transfer the study and cellar

Copy the study source and the entire cellar to a writable location on
the offline machine. Include the study’s hidden `.Rprofile` file and
`renv/activate.R`. Leave out local package libraries and personal
credentials. The remaining steps use this example layout.

``` text
C:/offline/
├── study/
│   ├── .Rprofile
│   ├── study.Rproj
│   ├── DESCRIPTION
│   ├── renv.lock
│   ├── renv/activate.R
│   └── extras/CodeToRun.R
└── cellar/
    ├── bootstrap/INSTALL.R
    ├── cellar.json
    ├── cellar.lock
    └── ... package archives
```

Make sure the matching version of R is installed. If any source packages
need compilation, install the matching Rtools and any required build
dependencies. For JDBC connections, also provide Java and the database
driver JAR.

## 3. Install the offline tools

Before opening the study project, run this command in Windows Command
Prompt. If Windows cannot find `Rscript` or `R`, use the full path to
`Rscript.exe` or `R.exe` in your R installation.

``` sh
Rscript --vanilla "C:/offline/cellar/bootstrap/INSTALL.R"
```

The script installs `studyGenerics` and its dependencies from the cellar
into `C:/offline/studyGenerics-library`. It works with a fresh R
installation.

## 4. Restore and verify the study library

From Command Prompt, start a clean R session outside the study project.

``` sh
R --vanilla
```

In that R session, make the tools available and install the study
dependencies.

``` r

.libPaths(c("C:/offline/studyGenerics-library", .libPaths()))

studyGenerics::installCellar(
  path = "C:/offline/cellar",
  project = "C:/offline/study"
)
```

Wait for the message confirming how many packages were verified in the
study library. If verification fails, send the error to the study team
before continuing. Once verification succeeds, close R.

## 5. Install and run the study

Open the study’s `.Rproj` file or start R in the study folder. Allow
`.Rprofile` to activate the project library. From the project root,
install the study package using the local files.

``` r

stopifnot(file.exists("DESCRIPTION"), file.exists("renv.lock"))
install.packages(".", repos = NULL, type = "source")
```

Open `extras/CodeToRun.R` and run the sections individually. Skip
[`renv::restore()`](https://rstudio.github.io/renv/reference/restore.html)
and `devtools::install()`. A warning that the project is out of sync can
occur when the Windows binaries differ from `renv.lock`.

1.  Run the study’s [`library()`](https://rdrr.io/r/base/library.html)
    call.
2.  Set the database connection, schemas and output folder for your
    site.
3.  Run the supplied `runStudy()` call and check the results in the
    output folder.
