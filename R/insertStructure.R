#' Set up study structure
#'
#' Creates the standard structure required for a new OMOP study package.
#' It creates folders, R scripts, tests and documentation and declares the
#' standard DARWIN EU®/OHDSI dependencies in the study package DESCRIPTION.
#' The study developer can then install the dependencies and create a lockfile.
#' The generated `README.Rmd` explains where to store partner ZIP files and
#' how to use `mergeStudy()` and `mergeDiagnostics()` in `R/mergeResults.R`.
#'
#' @param studyName Character string identifying the study, for example
#' `"P1-C1-001"`. Hyphens, spaces and slashes are removed to create the package name.
#' Names without a DARWIN study number are accepted with a warning.
#' @param path Character string identifying an existing study folder in which
#' the package will be created.
#' @param n_obj Number of study objectives, default `n_obj = 3`.
#'
#' @return
#' No return value.
#'
#' @examples
#' \dontrun{
#'
#' # Create the package in an existing study folder
#' study_path <- file.path(tempdir(), "P1-C1-001")
#' dir.create(study_path)
#' studyGenerics::insertStructure(
#'   studyName = "P1-C1-001",
#'   path = study_path
#' )
#'
#' # - Initialize NAMESPACE
#' devtools::document(pkg = study_path)
#'
#' # - Check package is valid
#' devtools::check(pkg = study_path)
#' }
#'
#' @export
insertStructure <- function(
    studyName,
    path,
    n_obj = 3
  ) {
  checkmate::assertCharacter(studyName, len = 1, any.missing = FALSE)
  checkmate::assertDirectoryExists(path)
  package_name <- gsub("[-[:space:]/]", "", studyName)
  if (!grepl("^[A-Za-z][A-Za-z0-9.]*$", package_name)) {
    cli::cli_abort(
      message = c(
        "x" = "{.arg studyName} must produce a valid R package name.",
        "i" = "Use a study name beginning with a letter and containing only letters, numbers, periods, and hyphens."
      )
    )
  }
  if (!grepl("P[0-9]{1}C[0-9]{1}[0-9]{3}(C[0-9]{1}[0-9]{3})?", package_name)) {
    cli::cli_warn("{.arg studyName} has no DARWIN study number (e.g. P1-C1-001).")
  }
  if (file.exists(file.path(path, "DESCRIPTION"))) {
    cli::cli_abort("{.path {path}} already contains a package DESCRIPTION file.")
  }

  requireInstall("rmarkdown")
  requireInstall("testthat")
  path <- normalizePath(path, winslash = "/")
  study_packages <- c(
    "omopgenerics", "PhenotypeR", "DrugExposureDiagnostics",
    "CohortConstructor", "IncidencePrevalence", "DrugUtilisation",
    "CohortCharacteristics", "CohortSurvival", "visOmopResults",
    "readr", "DarwinShinyModules"
  )
  usethis::create_package(
    path = path,
    fields = list(
      Package = package_name,
      Imports = paste(study_packages, collapse = ", "),
      Remotes = "darwin-eu/DarwinShinyModules"
    ),
    check_name = FALSE,
    open = FALSE
  )
  usethis::local_project(path)

  cli::cli_h1("Setting up study package structure")
  cli::cli_alert_info("Inserting documentation files...")
  insertDocs(package_name, path)

  cli::cli_alert_info("Inserting study files...")
  insertStudyFiles(package_name, path, n_obj)

  cli::cli_alert_info("Inserting test files...")
  insertTests(path)

  cli::cli_alert_success("Package structure created successfully.")
}

#' Insert default documentation files
#'
#' Creates `NEWS.md`, `README.Rmd`, `instructions.md` and an Apache `LICENSE.md`.
#'
#' @param  studyNumber Character string identifying the study number, e.g. `"P1-C1-001"`.
#' @param path A valid path to the study project in character.
#'
#' @return
#' No return value.
insertDocs <- function(
    studyNumber,
    path
    ) {
  withr::with_dir(path, {
    existing_files <- list.files(path)
    # NEWS.md
    usethis::use_news_md(open = FALSE)
    # README.Rms
    usethis::use_readme_rmd(open = FALSE)
    writeLines(defaultContentREADME(studyNumber), file.path(path, "README.Rmd"))
    # instructions.md
    writeLines(defaultContentInstructions(studyNumber), file.path(path, "instructions.md"))
    # LICENSE.md
    if ("LICENSE" %in% existing_files) {
      unlink(file.path(path, "LICENSE"))
    }
    usethis::use_apl2_license()
  })
}

#' Insert default study files
#'
#' Creates the `inst` and `extras` folders and populates the `R` folder with
#' ready files for standard study functions.
#'
#' @param studyNumber Character string identifying the study number, e.g. `"P1-C1-001"`.
#' @param path Character string identifying the path to the study project.
#' @param n_obj Number of study objectives, default `n_obj = 3`.
#'
#' @return
#' No return value.
insertStudyFiles <- function(
    studyNumber,
    path,
    n_obj = 3
    ) {
  withr::with_dir(path, {
    # R/
    if ("hello.R" %in% list.files(file.path(path, "R"))) {
      unlink(file.path(path, "R", "hello.R"))
    }
    usethis::use_r("createCohorts", open = FALSE)
    writeLines(createCohortsFun(), file.path(path, "R", "createCohorts.R"))
    usethis::use_r("runStudy", open = FALSE)
    writeLines(runStudyFun(n_obj), file.path(path, "R", "runStudy.R"))
    usethis::use_r("runDiagnostics", open = FALSE)
    writeLines(runDiagnosticsFun(), file.path(path, "R", "runDiagnostics.R"))
    usethis::use_r("utils", open = FALSE)
    usethis::use_r("globals", open = FALSE)
    usethis::use_r("mergeResults", open = FALSE)
    writeLines(mergeResultsFun(), file.path(path, "R", "mergeResults.R"))
    data_dirs <- c("archiving", "extras/shiny/results", "extras/shiny/results_diagnostics")
    usethis::use_git_ignore(paste0(data_dirs, "/"))
    usethis::use_build_ignore(data_dirs)
    for (i in 1:n_obj) {
      usethis::use_r(paste0("objective", i), open = FALSE)
    }
  })
  # man/
  if (!dir.exists(file.path(path, "man"))) {
    dir.create(file.path(path, "man"))
  }
  if ("hello.Rd" %in% list.files(file.path(path, "man"))) {
    unlink(file.path(path, "man", "hello.Rd"))
  }
  # inst/
  dir.create(file.path(path, "inst"))
  dir.create(file.path(path, "inst", "cohorts"))
  dir.create(file.path(path, "inst", "concept_sets"))
  # extras/
  dir.create(file.path(path, "extras"))
  invisible(file.create(file.path(path, "extras", "CodeToRun.R")))
  writeLines(defaultContentCodeToRun(studyNumber), file.path(path, "extras", "CodeToRun.R"))
  invisible(file.create(file.path(path, "extras", "pullConceptSetsFromAtlas.R")))
  # project file
  current_files <- list.files(path)
  if (length(current_files[stringr::str_detect(current_files, ".Rproj")]) > 1 && "StudyRepoTemplate.Rproj" %in% current_files) {
    unlink(file.path(path, "StudyRepoTemplate.Rproj"))
  }
}

#' Insert default test files
#'
#' Creates the `tests` folder and populates the `tests/testthat` folder with
#' a default test file for each script found in the `R` folder.
#'
#' @param path Character string identifying the path to the study project,
#' default `"."`.
#'
#' @return
#' No return value.
insertTests <- function(
    path
    ) {
  withr::with_dir(path, usethis::use_testthat())

  if (!dir.exists(file.path(path, "R")) | length(list.files(file.path(path, "R"))) == 0) {
    cli::cli_abort(
      message = c(
        "!" = "No .R files are found to generate tests",
        "x" = "The R folder in current project doesn't exist or is empty."
      )
    )
  }

  # Create test files for each script in R/ except globals.R
  for (script in list.files(file.path(path, "R"))) {
    if (script == "globals.R") {
      next
    } else{                                 # remove ".R"
      withr::with_dir(path, usethis::use_test(substr(script, 1, nchar(script) -2), open = FALSE))
    }
  }
}

#' Load default content for `createCohorts.R`
#'
#' @param path Character string identifying the path to the study project,
#' default `"."`.
#'
#' @return
#' A character vector containing the default contents of `createCohorts.R`.
createCohortsFun <- function(path = ".") {
    c("#' Creates a cohort set based on phenotype specifications",
      "#' @param cdm A cdm reference.",
      "#' @param path Folder where the concept sets to build the cohort are saved, in character.",
      "#' Default 'concept_sets'",
      "#' @param name Name of the new cohort set, in character.",
      "#' @param dbname Data source name in character. ",
      "#'",
      "#' @importFrom cli cli_alert_info",
      "#' @importFrom glue glue",
      "#' @importFrom checkmate assertDirectoryExists",
      "#' @importFrom desc desc_get",
      "#' @importFrom CohortConstructor conceptCohort",
      "#' @importFrom CodelistGenerator asCodelist",
      "#' @importFrom omopgenerics importConceptSetExpression settings",
      "#'",
      "#' @returns A cdm reference with the new created cohort ",
      "#' @export",
      "createCohorts <- function(",
      "   cdm,",
      "   path = 'concept_sets',",
      "   name,",
      "   dbname = 'TEST_DATA'",
      "  ) {",
      "  valid_dbnames <- studyGenerics::assertCdmNames(",
      "    labels = dbname,",
      "    expected = c(",
      "      \"BCR\", \"IQVIA LPD Belgium\", \"UZA\", \"NAJS\", \"DK-DHR\",",
      "      \"EBB\", \"HARMONY Platform\", \"HARMONY-ALL\", \"HARMONY-AML\",",
      "      \"HARMONY-CML\", \"HARMONY-MM\", \"FinOMOP-ACI Varha\", \"FinOMOP-HUS\",",
      "      \"FinOMOP-TaUH Pirha\", \"FinOMOP-THL\", \"APHM\", \"CDW Bordeaux\",",
      "      \"SNDS\", \"InGef RDB\", \"IQVIA DA Germany\", \"UMD\", \"PGH\", \"SUCD\",",
      "      \"Pedianet\", \"POLIMI\", \"LDH\", \"CRN\", \"NLHR\", \"NLHR@UiO:PERINATAL\",",
      "      \"EMDB-ULSEDV\", \"EMDB-ULSGE\", \"EMDB-ULSRA\", \"ULSM-RT\", \"BIFAP\",",
      "      \"H12O\", \"HUVM\", \"IMASIS\", \"PRISIB\", \"SIDIAP\", \"VID\", \"HI-SPEED\",",
      "      \"IPCI\", \"NCR\", \"CPRD AURUM\", \"CPRD Aurum Linked\", \"CPRD GOLD\",",
      "      \"UKBB\", \"IQVIA US - AmbEMR\", \"IQVIA US - PMTX+\"",
      "    )",
      "  )",
      "  pathToCohortJsonFiles <- system.file(",
      "    path,",
      "    package = desc::desc_get(\"Package\")",
      "    )",
      "  checkmate::assertDirectoryExists(pathToCohortJsonFiles)",
      "  cli::cli_alert_info(",
      "    glue::glue(",
      "      \"Creating codelist from {pathToCohortJsonFiles}\"",
      "      )",
      "    )",
      "  codelist <- omopgenerics::importConceptSetExpression(",
      "    path = pathToCohortJsonFiles,",
      "    type = \"json\"",
      "  )",
      " ",
      "  cdm[[name]] <- CohortConstructor::conceptCohort(",
      "    cdm,",
      "    conceptSet = codelist,",
      "    name = name,",
      "    exit = \"event_end_date\",",
      "    overlap = \"merge\",",
      "    table = NULL,",
      "    useRecordsBeforeObservation = FALSE,",
      "    useSourceFields = FALSE,",
      "    subsetCohort = NULL,",
      "    subsetCohortId = NULL",
      "    ) ",
      " ",
      "  return(cdm)",
      "}"
    )
}

#' Load default content for `runStudy.R`
#'
#' @param n_obj Number of study objectives to include in the workflow,
#' default `3`.
#'
#' @return
#' A character vector containing the default contents of `runStudy.R`.
runStudyFun <- function(n_obj = 3) {
  objective_calls <- unlist(lapply(seq_len(n_obj), function(i) {
    objective <- paste0("objective", i)
    c(
      "",
      paste0("  # --- Run ", objective, " ---"),
      paste0("  ", objective, "_results <- ", objective, "("),
      "    cdm = cdm,",
      "    resultsDir = resultsDir,",
      "    minCell = minCell",
      "  )"
    )
  }))

  c(
    "#' Runs the study workflow.",
    "#'",
    "#' Validates the database identifier, creates the result folders and log files,",
    "#' runs each study objective, and creates a zip archive with the results.",
    "#'",
    "#' @param cdm A cdm reference.",
    "#' @param dbname Character string giving the data source name.",
      "#' @param outputDir Character string giving the base output directory.",
    "#' @param test Logical indicating whether to run in test mode with a minimum",
    "#' cell count of `0` instead of `5`.",
    "#'",
    "#' @returns Invisibly returns `NULL`. The main side effects are writing study",
    "#' results to `outputDir` and creating a zip archive of the results.",
    "#'",
    "#' @importFrom ParallelLogger logInfo",
    "#' @importFrom studyGenerics assertCdmNames createResultsDir setLoggers zipStudyFiles",
    "#'",
    "#' @export",
    "",
    "runStudy <- function(",
    "  cdm,",
    "  dbname = 'TEST_DATA',",
      "  outputDir,",
    "  test = FALSE",
    ") {",
    "",
    "  # --- Validate database name ---",
    "  assertCdmNames(dbname)",
    "",
    "  # --- Create results folders ---",
    "  logInfo(\"Defining output directories\")",
    "  directories <- createResultsDir(outputDir, dbname)",
    "  outputDir <- directories$outputDir",
    "  resultsDir <- directories$resultsDir",
    "  resultsDirName <- directories$resultsDirName",
    "",
    "  # --- Create log files ---",
    "  setLoggers(resultsDir)",
    "",
    "  if (test) {",
    "    minCell <- 0",
    "  } else {",
    "    minCell <- 5",
    "  }",
    "",
    "  # Define each objective function in its corresponding objective<n>.R file.",
    objective_calls,
    "",
    "  # --- Export results ---",
    "  zipStudyFiles(outputDir, resultsDirName, dbname)",
    "  logInfo(\"-- Thank you for running the study!\")",
    "  invisible()",
    "}"
  )
}

#' Load default content for `runDiagnostics.R`
#'
#' @param path Character string identifying the path to the study project,
#' default `"."`.
#'
#' @return
#' A character vector containing the default contents of `runDiagnostics.R`.
runDiagnosticsFun <- function(path = ".") {
  c(
    "#' Runs the diagnostics workflow.",
    "#'",
    "#' Creates the study result folders, validates the database identifier, builds",
    "#' the cohorts, runs PhenotypeR diagnostics for the generated cohorts,",
    "#' and writes a zip archive with the results to `outputDir`.",
    "#'",
    "#' @param cdm A cdm reference.",
    "#' @param dbname Data source name in character.",
    "#' @param outputDir Character string with the base output directory where study",
    "#' results, logs, and the final zip archive will be written.",
    "#' @param test Logical indicating whether to run in test mode with a minimum",
    "#' cell count of `0` instead of `5`.",
    "#'",
    "#' @returns Invisibly returns `NULL`. The main side effects are writing",
    "#' diagnostics output to `outputDir` and creating a zip archive of the results.",
    "#'",
    "#' @importFrom checkmate assertDirectoryExists assertFileExists",
    "#' @importFrom glue glue",
    "#' @importFrom omopgenerics bind exportSummarisedResult",
    "#' @importFrom ParallelLogger addDefaultFileLogger logInfo",
    "#' @importFrom CohortCharacteristics summariseLargeScaleCharacteristics",
    "#' @importFrom PatientProfiles addSex addAge",
    "#' @importFrom zip zip",
    "#'",
    "#' @export",
    "",
    "runDiagnostics <- function(",
    "  cdm,",
    "  dbname = 'TEST_DATA',",
    "  outputDir,",
    "  test = FALSE",
    ") {",
    "",
    "  # --- Validate database name ---",
    "  valid_dbnames <- studyGenerics::assertCdmNames(",
    "    labels = dbname,",
    "    expected = c(",
    "      \"BCR\", \"IQVIA LPD Belgium\", \"UZA\", \"NAJS\", \"DK-DHR\",",
    "      \"EBB\", \"HARMONY Platform\", \"HARMONY-ALL\", \"HARMONY-AML\",",
    "      \"HARMONY-CML\", \"HARMONY-MM\", \"FinOMOP-ACI Varha\", \"FinOMOP-HUS\",",
    "      \"FinOMOP-TaUH Pirha\", \"FinOMOP-THL\", \"APHM\", \"CDW Bordeaux\",",
    "      \"SNDS\", \"InGef RDB\", \"IQVIA DA Germany\", \"UMD\", \"PGH\", \"SUCD\",",
    "      \"Pedianet\", \"POLIMI\", \"LDH\", \"CRN\", \"NLHR\", \"NLHR@UiO:PERINATAL\",",
    "      \"EMDB-ULSEDV\", \"EMDB-ULSGE\", \"EMDB-ULSRA\", \"ULSM-RT\", \"BIFAP\",",
    "      \"H12O\", \"HUVM\", \"IMASIS\", \"PRISIB\", \"SIDIAP\", \"VID\", \"HI-SPEED\",",
    "      \"IPCI\", \"NCR\", \"CPRD AURUM\", \"CPRD Aurum Linked\", \"CPRD GOLD\",",
    "      \"UKBB\", \"IQVIA US - AmbEMR\", \"IQVIA US - PMTX+\"",
    "    )",
    "  )",
    "",
    "  # --- Create results folders ---",
    "  ParallelLogger::logInfo(\"Defining output directories\")",
    "  directories <- studyGenerics::createResultsDir(",
    "    outputDir,",
    "    dbname",
    "  )",
    "  outputDir <- directories$outputDir",
    "  resultsDir <- directories$resultsDir",
    "  resultsDirName <- directories$resultsDirName",
    "  checkmate::assertDirectoryExists(resultsDir)",
    "  execution_date <- format(",
    "    Sys.Date(),",
    "    format='%Y%m%d'",
    "  )",
    "  if (test) {",
    "    minCell <- 0",
    "  } else {",
    "    minCell <- 5",
    "  }",
    "",
    "  # --- Create log file ---",
    "  ParallelLogger::logInfo(\"Creating log file\")",
    "  logFileName <- file.path(resultsDir, \"log.txt\")",
    "  ParallelLogger::addDefaultFileLogger(logFileName)",
    "",
    "  # --- Create cohorts ---",
    "  ParallelLogger::logInfo(\"Generating cohorts\")",
    "  cdm <- createCancerCohorts(",
    "    cdm,",
    "    path = \"cancer_cohorts\",",
    "    name = \"cancer_cohorts\"",
    "  )",
    "",
    "  # --- Run PhenotypeR diagnostics ---",
    "  if (!requireNamespace(\"PhenotypeR\", quietly = TRUE)) {",
    "    stop(",
    "      \"Package 'PhenotypeR' is required when 'diagnostics = TRUE'.\",",
    "      call. = FALSE",
    "    )",
    "  }",
    "  ",
    "  ParallelLogger::logInfo(\"Running Diagnostics\")",
    "  ",
    "  result_diagnostics <- cdm$cancer_cohorts |>",
    "    PhenotypeR::phenotypeDiagnostics(",
    "      databaseDiagnostics = list(",
    "        snapshot = TRUE,",
    "        personTableSummary = TRUE,",
    "        observationPeriodsSummary = TRUE",
    "      ),",
    "      codelistDiagnostics = list(",
    "        achillesCodeUse = TRUE,",
    "        orphanCodeUse = TRUE,",
    "        cohortCodeUse = TRUE,",
    "        drugDiagnostics = NULL,",
    "        drugDiagnosticsSample = NULL,",
    "        measurementDiagnostics = NULL,",
    "        measurementDiagnosticsSample = NULL",
    "      ),",
    "      cohortDiagnostics = list(",
    "        cohortCount = TRUE,",
    "        cohortCharacteristics = TRUE,",
    "        largeScaleCharacteristics = TRUE,",
    "        compareCohorts = TRUE,",
    "        cohortSurvival = NULL,",
    "        cohortSample = NULL,",
    "        matchedSample = NULL",
    "      ),",
    "      populationDiagnostics = list(",
    "        incidence = TRUE,",
    "        periodPrevalence = TRUE,",
    "        populationSample = NULL,",
    "        populationDateRange = as.Date(c(NA, NA))",
    "      ),",
    "      stagingDirectory = NULL",
    "    )",
    "",
    "  file_name_diagnostics <- paste(",
    "    \"diagnostics\",",
    "    \"{cdm_name}_{date}.csv\",",
    "    sep = \"_\"",
    "  )",
    "  ParallelLogger::logInfo(",
    "    glue::glue(",
    "      \"Exporting PhenotypeDiagnostics results for: {file_name_diagnostics}\"",
    "    )",
    "  )",
    "",
    "  omopgenerics::exportSummarisedResult(",
    "    result_diagnostics,",
    "    fileName = file_name_diagnostics,",
    "    path = resultsDir,",
    "    minCellCount = minCell",
    "  )",
    "  ParallelLogger::logInfo(",
    "    glue::glue(",
    "      \"PhenotypeDiagnostics completed; results in folder: {resultsDir}\"",
    "    )",
    "  )",
    "",
    "  ParallelLogger::logInfo(",
    "    \"Exporting results in zip format\"",
    "  )",
    "  zipFileName <- glue::glue(",
    "    \"{resultsDir}/results_diagnostics_{dbname}_{format(Sys.Date(), format='%Y%m%d')}.zip\"",
    "  )",
    "  zip::zip(",
    "    zipfile = zipFileName,",
    "    files = resultsDirName,",
    "    root = outputDir",
    "  )",
    "  checkmate::assertFileExists(zipFileName)",
    "  ParallelLogger::logInfo(\"-- Thank you for running the diagnostics!\")",
    "}"
  )
}

#' Load default content for `mergeResults.R`
#'
#' @return
#' A character vector containing the default contents of `mergeResults.R`.
mergeResultsFun <- function() {
  extract <- c(
    "  checkmate::assertString(results_shiny, min.chars = 1)",
    "  extracted <- tempfile(\"merge-\")",
    "  on.exit(unlink(extracted, recursive = TRUE), add = TRUE)",
    "  studyGenerics::unZipStudyFiles(",
    "    path = path, pattern = pattern, negate = negate,",
    "    recursive = recursive, outputDir = extracted",
    "  )",
    ""
  )
  save <- c(
    "  if (!length(files)) {",
    "    stop(\"No matching result CSV files found in the selected archives.\")",
    "  }",
    "  results <- omopgenerics::importSummarisedResult(files)",
    "  if (!nrow(results)) {",
    "    stop(\"No summarised results could be imported.\")",
    "  }",
    "",
    "  if (!dir.exists(dirname(output))) {",
    "    dir.create(dirname(output), recursive = TRUE)",
    "  }",
    "  saveRDS(results, output)",
    "  invisible(NULL)",
    "}"
  )
  c(
    "#' Merge partner results for the study's Shiny app",
    "#'",
    "#' @param path Folder containing the partner ZIP files for one run.",
    "#' @param results_shiny Shiny app directory for the merged results.",
    "#' @param pattern Regular expression matched against archive paths.",
    "#' @param negate If TRUE, select archives that do not match the pattern.",
    "#' @param recursive Search partner subdirectories for archives.",
    "#' @returns Invisibly returns NULL after writing `results/study.rds` or",
    "#'   `results_diagnostics/diagnostics.rds` under `results_shiny`.",
    "#' @keywords internal",
    "#' @rdname mergeResults",
    "mergeStudy <- function(",
    "    path,",
    "    results_shiny,",
    "    pattern = \"(^|/)results_(?!diagnostics_)[^/]+[.]zip$\",",
    "    negate = FALSE,",
    "    recursive = TRUE",
    "    ) {",
    extract,
    "  # A study ZIP can also contain CSV files from an earlier diagnostics run.",
    "  files <- list.files(",
    "    extracted, pattern = \"[.]csv$\", recursive = TRUE, full.names = TRUE",
    "  )",
    "  files <- files[!startsWith(basename(files), \"diagnostics_\")]",
    "  output <- file.path(results_shiny, \"results\", \"study.rds\")",
    save,
    "",
    "#' @rdname mergeResults",
    "mergeDiagnostics <- function(",
    "    path,",
    "    results_shiny,",
    "    pattern = \"(^|/)results_diagnostics_[^/]+[.]zip$\",",
    "    negate = FALSE,",
    "    recursive = TRUE",
    "    ) {",
    extract,
    "  files <- list.files(",
    "    extracted, pattern = \"^diagnostics_.*[.]csv$\", recursive = TRUE, full.names = TRUE",
    "  )",
    "  output <- file.path(results_shiny, \"results_diagnostics\", \"diagnostics.rds\")",
    save
  )
}

#' Load default content for `README.Rmd`
#'
#' @param studyNumber Character string identifying the study number, e.g. `"P1-C1-001"`.
#'
#' @return
#' A character vector containing the default contents of `README.Rmd`, to be
#' rendered into `README.md` through .
defaultContentREADME <- function(studyNumber) {
  c(
    "![](man/figures/darwin-eu_logo.png)",
    "",
    "[Study title]",
    "=============",
    "",
    paste0("**DARWIN EU ID:** ", studyNumber),
    "",
    "**HMA-EMA Study Catalogue:** **[EUPAS-](add link)**",
    "",
    "**Results Explorer:** **[Web Application](add link)**",
    "",
    "**Study Description:**",
    "",
    "(add text from HMA-EMA Study Catalogue here)",
    "",
    "**Study development:**",
    "",
    "From the new project, run `renv::init(bare = TRUE)`, `renv::install()` and `renv::snapshot()` to install the declared dependencies and create the lockfile for study partners.",
    "",
    "**Instructions:**",
    "",
    "The instructions on how to run the study code are provided in the [instructions.md](instructions.md) file.",
    "",
    "**Archiving and merging partner results**",
    "",
    "Keep the original ZIPs under `archiving/execution/01. Data/`, with one folder",
    "per run and one subfolder per partner. Keep only the selected ZIP for each",
    "partner and analysis in that run. For example, Run 1 contains diagnostics",
    "and Run 2 contains study results.",
    "",
    "```text",
    "archiving/execution/01. Data/",
    "  01. Run 1/",
    "    IPCI/results_diagnostics_IPCI_20261201.zip",
    "    SIDIAP/results_diagnostics_SIDIAP_20261201.zip",
    "  02. Run 2/",
    "    IPCI/results_IPCI_20261215.zip",
    "    SIDIAP/results_SIDIAP_20261215.zip",
    "```",
    "",
    "From the study project root, run the following after receiving the ZIPs.",
    "",
    "```r",
    "source(\"R/mergeResults.R\")",
    "mergeDiagnostics(\"archiving/execution/01. Data/01. Run 1\", \"extras/shiny\")",
    "mergeStudy(\"archiving/execution/01. Data/02. Run 2\", \"extras/shiny\")",
    "```",
    "",
    "The functions combine the partners' summaries in",
    "`extras/shiny/results_diagnostics/diagnostics.rds` and",
    "`extras/shiny/results/study.rds`. Rerunning a merge replaces its RDS file.",
    "The original ZIPs stay in place. Git and R package builds ignore these data folders.",
    "",
    "**Disclaimer:**",
    "",
    "This study code is developed for execution on the selected data sources of the DARWIN EU Data Network as described in the study protocol.",
    "While the DARWIN EU Coordination Centre does not provide support to external users of this code, we welcome feedback via our email address (enquiries@darwin-eu.org).",
    "",
    "**License:**",
    "",
    "This software is distributed under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0) on an \"AS IS\" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.",
    "",
    "For more information about DARWIN EU<sup>\u00ae</sup> see [www.darwin-eu.org](https://www.darwin-eu.org).",
    "",
    "Copyright 2026 European Medicines Agency."
  )
}

#' Load default content for `instructions.md`
#'
#' @param studyNumber Character string identifying the study number, e.g. `"P1-C1-001"`.
#'
#' @return
#' A character vector containing the default contents of `instructions.md`.
defaultContentInstructions <- function(studyNumber) {
  c(
    "# Instructions",
    "",
    "The example execution code is also available in `extras/CodeToRun.R`.",
    "",
    "## 1. Install Dependencies",
    "",
    "**Offline Windows setup.** Before opening the project, run the following in a terminal",
    "using the path to the cellar supplied with the study.",
    "",
    "```sh",
    "Rscript --vanilla \"path/to/cellar/bootstrap/INSTALL.R\"",
    "```",
    "",
    "Follow the restore and library check printed by the installer. If any packages",
    "are missing, send the list to the study team. Once the check passes, open the",
    "project and continue with section 2.",
    "",
    "**Online setup.** Make sure `renv` is installed:",
    "",
    "```r",
    "install.packages(\"renv\")",
    "```",
    "",
    "Restore the project library from the lock file:",
    "",
    "```r",
    "renv::restore()",
    "```",
    "",
    "## 2. Install the Package",
    "",
    "For an offline installation, run `install.packages(\".\", repos = NULL, type = \"source\")` from the project root.",
    "",
    "For an online installation, use `Build` -> `Install and Restart` in RStudio, or run:",
    "",
    "```r",
    "devtools::install()",
    "```",
    "",
    "Then load the package:",
    "",
    "```r",
    paste0("library(", studyNumber, ")"),
    "```",
    "",
    "## 3. Configure the Database Connection",
    "",
    "Set the connection details for your environment:",
    "",
    "```r",
    "server <- Sys.getenv(\"host\")",
    "user <- Sys.getenv(\"user\")",
    "password <- Sys.getenv(\"password\")",
    "port <- Sys.getenv(\"port\")",
    "```",
    "",
    "Set the output location and CDM details:",
    "",
    "```r",
    "outputDir <- \"...\"",
    "cdmDatabaseSchema <- \"...\"",
    "cohortDatabaseSchema <- \"...\"",
    "cohortTable <- \"...\"",
    "dbname <- \"...\"",
    "```",
    "",
    "Create the database connection and CDM reference:",
    "",
    "```r",
    "db_name <- \"...\"",
    "",
    "conn <- DBI::dbConnect(",
    "   drv = RPostgres::Postgres(), # or the driver for another DBMS",
    "   host = server,",
    "   user = user,",
    "   password = password,",
    "   port = port",
    ")",
    "",
    "cdm <- CDMConnector::cdmFromCon(",
    "   con = conn,",
    "   cdmSchema = cdmDatabaseSchema,",
    "   writeSchema = cohortDatabaseSchema,",
    "   cdmName = db_name",
    ")",
    "```",
    "",
    "## 4. Run the Study",
    "",
    "Execute the study with the required options:",
    "",
    "```r",
    paste0(studyNumber, "::runStudy("),
    "  ...",
    ")",
    "```",
    "",
    "## 5. Review the Results",
    "",
    "If the study was successful, use the code below to review the results.",
    "",
    "```",
    "...",
    "```",
    "",
    "## 6. Return Results to the CC",
    "",
    paste0("After reviewing the outputs, please upload the ZIP file to the `", studyNumber, "` folder in the Data Transfer Zone (DTZ).")
  )
}

#' Load default content for `CodeToRun.R`
#'
#' @param studyNumber Character string identifying the study number, e.g. `"P1-C1-001"`.
#'
#' @return
#' A character vector containing the default contents of `extras/CodeToRun.R`.
defaultContentCodeToRun <- function(studyNumber) {
  c(
    "# *******************************************************",
    paste0("# ", studyNumber, ": Code to Run"),
    "# *******************************************************",
    "",
    "# This script mirrors the execution steps described in instructions.md.",
    "# Update the placeholder values before running the study.",
    "",
    "# *******************************************************",
    "# SECTION 1: Install dependencies",
    "# ******************************************************",
    "",
    "# Offline Windows users: complete the cellar setup in instructions.md first.",
    "# Then start at section 2 and run the remaining sections individually.",
    "",
    "# With renv installed, restore the project library from the supplied lockfile",
    "renv::restore()",
    "",
    "# *******************************************************",
    "# SECTION 2: Install and load the package",
    "# *******************************************************",
    "",
    "# Offline: from the project root run install.packages(\".\", repos = NULL, type = \"source\").",
    "# Then continue at the library() call below.",
    "# Online: in RStudio, use Build -> Install and Restart",
    "# Or install from the project root with:",
    "devtools::install()",
    "",
    "# Then load the package",
    paste0("library(", studyNumber, ")"),
    "",
    "# *******************************************************",
    "# SECTION 3: Configure the database connection",
    "# *******************************************************",
    "",
    "# The name/acronym for the database.",
    "# Choose yours between \"BCR\", \"IQVIA LPD Belgium\", \"UZA\", \"NAJS\", \"DK-DHR\",\"EBB\",",
    "# \"HARMONY Platform\", \"HARMONY-ALL\", \"HARMONY-AML\", \"HARMONY-CML\", \"HARMONY-MM\", ",
    "# \"FinOMOP-ACI Varha\", \"FinOMOP-HUS\", \"FinOMOP-TaUH Pirha\", \"FinOMOP-THL\",",
    "# \"APHM\", \"CDW Bordeaux\", \"SNDS\", \"InGef RDB\", \"IQVIA DA Germany\", \"UMD\", \"PGH\",",
    "# \"SUCD\", \"Pedianet\", \"POLIMI\", \"LDH\", \"CRN\", \"NLHR\", \"NLHR@UiO:PERINATAL\",",
    "# \"EMDB-ULSEDV\", \"EMDB-ULSGE\", \"EMDB-ULSRA\", \"ULSM-RT\", \"BIFAP\", \"H12O\",",
    "# \"HUVM\", \"IMASIS\", \"PRISIB\", \"SIDIAP\", \"VID\", \"HI-SPEED\", \"IPCI\",",
    "# \"NCR\", \"CPRD AURUM\", \"CPRD Aurum Linked\", \"CPRD GOLD\", \"UKBB\", \"IQVIA US - AmbEMR\",",
    "# \"IQVIA US - PMTX+\"",
    "",
    "db_name <- \"\"",
    "",
    "# Database connection details",
    "# In this study we also use the DBI package to connect to the database",
    "# set up the dbConnect details below",
    "# https://darwin-eu.github.io/CDMConnector/articles/DBI_connection_examples.html",
    "# for more details.",
    "# You may need to install another package for this, e.g. for Postgres:",
    "# db <- dbConnect(",
    "#   drv = RPostgres::Postgres(),",
    "#   dbname = db_name,",
    "#   port = port,",
    "#   host = host,",
    "#   user = user,",
    "#   password = password",
    "# )",
    "db <- DBI::dbConnect()",
    "",
    "# The name of the schema that contains the OMOP CDM with patient-level data",
    "cdm_schema <- \"\"",
    "",
    "# A prefix for all permanent tables in the database",
    "write_prefix <- \"\"",
    "",
    "# The name of the schema where results tables will be created",
    "write_schema <- \"\"",
    "",
    "# The name of the schema where the achilles tables are",
    "achilles_schema <- \"\"",
    "",
    "# minimum counts that can be displayed according to data governance",
    "minCellCount <- 5",
    "",
    "# Create cdm object ----",
    "cdm <- CDMConnector::cdmFromCon(",
    "   con = db,",
    "   cdmSchema = cdm_schema,",
    "   writeSchema = write_schema,",
    "   writePrefix = write_prefix,",
    "   cdmName = db_name,",
    "   achillesSchema = achilles_schema",
    ")",
    "",
    "# *******************************************************",
    "# SECTION 4: Run the code",
    "# *******************************************************",
    "",
    "# Execute the diagnostics or the study code",
    paste0("# ", studyNumber, "::runStudy(...)"),
    "",
    "# *******************************************************",
    "# SECTION 5: Review the results",
    "# *******************************************************",
    "",
    "# Diagnostics results",
    "# ...",
    "#",
    "# Study results",
    "# ..."
  )
}
