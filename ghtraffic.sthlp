{smcl}
{* *! version 0.2.1  26dec2026}{...}
{vieweralsosee "ghpull" "help ghpull"}{...}
{vieweralsosee "ghlog" "help ghlog"}{...}
{title:Title}

{phang}
{bf:ghtraffic} {hline 2} Views and clones of GitHub repositories in the last 14 days


{title:Syntax}

{p 8 16 2}
{cmd:ghtraffic} [{cmd:,} {it:options}]

{synoptset 22}{...}
{synopthdr}
{synoptline}
{synopt:{opt user(name)}}GitHub user whose public repositories are shown; default is the owner of the token{p_end}
{synopt:{opt repo:s(list)}}only these repositories, as {it:name} or {it:owner/name}; default is all public ones{p_end}
{synopt:{opt token:file(file)}}file with the GitHub token; default {cmd:.ghtraffic_token} in your user folder{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:ghtraffic} displays the numbers GitHub shows under Insights > Traffic for each repository: views, unique
visitors, clones and unique cloners in the last 14 days. The results are stored in {cmd:r()}. The data in memory are not
changed.

{pstd}
Visitors and cloners have no total, because the same person can visit several repositories.


{title:Token}

{pstd}
On GitHub, open Settings > Developer settings > Personal access tokens > Fine-grained tokens and generate one with
access to {it:All repositories} and the repository permission {it:Administration: Read-only}. With {it:Only select}
{it:repositories} instead, the public repositories that are not selected are reported as skipped. Save the token as the
only text in the file {cmd:.ghtraffic_token} in your user folder (on Windows {cmd:C:\Users\}{it:name}). The environment
variable {cmd:GHTRAFFIC_TOKEN} can be used instead.

{pstd}
{cmd:ghtraffic} requires Stata 17 or later.


{title:Examples}

{phang}{cmd:. ghtraffic}{p_end}
{phang}{cmd:. ghtraffic, repos(docx stcoxem)}{p_end}
{phang}{cmd:. matrix list r(traffic)}{p_end}


{title:Stored results}

{synoptset 16 tabbed}{...}
{p2col 5 16 20 2: Scalars}{p_end}
{synopt:{cmd:r(N_repos)}}number of repositories{p_end}
{synopt:{cmd:r(views)}}total views{p_end}
{synopt:{cmd:r(clones)}}total clones{p_end}
{p2col 5 16 20 2: Macros}{p_end}
{synopt:{cmd:r(repos)}}repositories, in the order of the rows of {cmd:r(traffic)}{p_end}
{synopt:{cmd:r(failed)}}repositories skipped because of an error{p_end}
{p2col 5 16 20 2: Matrices}{p_end}
{synopt:{cmd:r(traffic)}}one row per repository; columns views, visitors, clones, cloners{p_end}


{title:AI disclosure}

{pstd}
This command was developed using substantial work from Claude AI (Anthropic), with human supervision.
{p_end}


{title:Author}

{pstd}
Barna Szabó-Söderberg{break}
{it:Karolinska Institutet}
{p_end}
