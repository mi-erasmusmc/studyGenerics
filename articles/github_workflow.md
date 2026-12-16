# A GitHub Workflow for Study Development

This example follows a change from a GitHub issue to a merged pull
request. Run each step separately. The commands create an issue, push a
branch and open a pull request in the repository you have open.

Use a test repository if you want to try the workflow. You need
`studyGenerics`, `gh` and `gert`, a GitHub remote named `origin`, and a
local `develop` branch that tracks `origin/develop`. Configure GitHub
access for both the API and Git. For example, `gh` can read `GITHUB_PAT`
from your user `.Renviron`.

If needed, install the two packages for GitHub and Git.

``` r

install.packages(c("gh", "gert"))
```

## 1. Check the repository

Open R in the root of your repository. Check the owner and repository
name. Start on an up-to-date `develop` branch with no local changes.

``` r

gh::gh_tree_remote()
stopifnot(
  gh::gh_token_exists(),
  gert::git_branch() == "develop",
  nrow(gert::git_status()) == 0
)
```

## 2. Create an issue and a branch

Edit the title and description for your change. Use at least two words
in the title. Run this block once.

``` r

title <- "Add study outcome"
issue <- studyGenerics::issueOpen(
  title = title,
  body = "Include a second outcome in objective 1.",
  newBranch = TRUE
)
issue
gert::git_branch()
```

For issue 42 the branch is `42_add_study`. The function checks it out
and pushes it to `origin`.

## 3. Open a pull request

Make the change, run the tests, then commit and push your work using
your usual Git tools. Stay on the issue branch. In the same R session,
use the issue URL to link the pull request to the issue.

``` r

pull <- studyGenerics::pullRequest(
  title = title,
  body = paste0("Closes #", basename(issue)),
  base = "develop"
)
pull
```

Open the returned URL to check the changes. Follow your team’s review
process and merge the pull request on GitHub.

## 4. Return to develop

Once the pull request has been merged and your working folder is clean,
switch back to `develop` and pull the latest changes.

``` r

stopifnot(nrow(gert::git_status()) == 0)
studyGenerics::devCheckout()
gert::git_branch()
```

The last line should return `"develop"`.
