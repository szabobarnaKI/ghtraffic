# ghtraffic: views and clones of your GitHub repositories, in Stata

`ghtraffic` shows the numbers of GitHub's **Insights > Traffic** page for all your public repositories in one table:
views, unique visitors, clones and unique cloners in the last 14 days, most viewed first. The results are stored in
`r()`, and the data in memory are not changed.

Requires Stata 17 or later. So far, ghtraffic has been tested on Stata 19 on Windows.

## Install

```stata
net install ghtraffic, from("https://raw.githubusercontent.com/szabobarnaKI/ghtraffic/main/") replace
```

## Token

GitHub does not show traffic numbers publicly, not even for public repositories, so the command needs a token:

1. On GitHub, open Settings > Developer settings > Personal access tokens > Fine-grained tokens and click
   **Generate new token**.
2. Repository access: **All repositories**. (With **Only select repositories**, public repositories that are not
   selected are reported as skipped.)
3. Permissions: the repository permission **Administration**, **Read-only**.
4. Save the token as the only text in the file `.ghtraffic_token` in your user folder (on Windows `C:\Users\<name>`).

The environment variable `GHTRAFFIC_TOKEN` can be used instead of the file. Keep the token private: do not put it in a
do-file, a log or a repository.

## Usage

```stata
ghtraffic
ghtraffic, repos(mycmd othercmd)
matrix list r(traffic)
```

| Option | Meaning |
|---|---|
| `user(name)` | GitHub user whose public repositories are shown; default: the owner of the token |
| `repos(list)` | only these repositories, as `name` or `owner/name` |
| `tokenfile(file)` | file with the token; default `.ghtraffic_token` in your user folder |

Stored results: `r(N_repos)`, `r(views)`, `r(clones)`, `r(repos)`, `r(failed)` and the matrix `r(traffic)`; see
`help ghtraffic`.

GitHub keeps traffic numbers for 14 days only, and `ghtraffic` does not store them for longer. Clones include those made
by automated tools.

## Files

- `ghtraffic.ado`: the command
- `ghtraffic.sthlp`: the help file
- `ghtraffic.pdf`: the help file as PDF, for reading without Stata
- `ghtraffic.pkg`, `stata.toc`: package files for `net install`

## AI disclosure

This command was developed using substantial work from Claude AI (Anthropic), with human supervision.

## Author

Barna Szabó-Söderberg, Karolinska Institutet
