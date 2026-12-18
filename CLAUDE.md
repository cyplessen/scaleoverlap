# scaleoverlap: notes for Claude Code

R package + Shiny app that quantifies and draws the content overlap between
measurement scales. Owner: Yves (Constantin Yves Plessen). This file is
public: it holds nothing about unpublished papers, co-authors or instrument
wording.

## Two repositories (since 2026-12-11)

- `cyplessen/scaleoverlap` (this one, `~/git/scaleoverlap`): the package and
  nothing else. All package code is written here. Public once Yves switches
  it; Zenodo archives its releases.
- `cyplessen/scaleoverlap-papers` (private, `~/git/scaleoverlap-papers`): the
  paper drafts, their item banks, the item database with instrument wording,
  the double rating and the coding sheets. It uses this package as an
  installed package (`library(scaleoverlap)`, installed from a tag), never by
  path.
- Never copy instrument wording, paper drafts, publisher PDFs or anything of
  the papers repository into this one. `.gitignore` lists those paths as a
  guard.
- The example banks in `inst/extdata/` are copies of the banks in the papers
  repository (`data/`), refreshed by hand when a release needs it. The papers
  repository is where codings change.

## Release and DOI

- v0.1.0 was published on 2026-12-11 as a GitHub pre-release and archived on
  Zenodo: concept DOI 10.5281/zenodo.25098522 (always the latest version, used
  in README, CITATION.cff and inst/CITATION), version DOI
  10.5281/zenodo.25098523. Every later GitHub release gets a new version DOI
  automatically (Zenodo webhook on the repo). Yves's ORCID
  (0000-0002-4907-3505) is in CITATION.cff, .zenodo.json and DESCRIPTION.
- v0.2.0 (the embedding check) was published on 2026-12-18 as a GitHub
  pre-release on commit 5a2188e, version DOI 10.5281/zenodo.25384315. Yves
  publishes releases himself: a cloud session of Claude may not create a
  release or push a tag, so it prepares the release page with tag, target
  and notes filled in.
- The repo and the website (https://cyplessen.github.io/scaleoverlap/, GitHub
  Pages from gh-pages) are public since 2026-12-11.
- Eiko Fried agreed by email on 2026-12-11 that the coding of Fried (2017)
  may be redistributed in this package. The supplement is under Elsevier's
  standard licence. His corrected code is on OSF (https://osf.io/zs2cn/); the
  correction changes only the averaging, and the bank reproduces the
  corrected matrix exactly (a test checks the mean overlap of 0.41).
- The only instrument wording in the repository is in labels of the TMS-28,
  which is CC BY 4.0. All other banks hold short content labels.

## Distribution: R-universe (since 2026-12-15)

- Yves decided on 2026-12-15 not to submit to CRAN for now, because he does
  not want the maintenance deadlines that come with it. The package is
  published on R-universe instead:
  https://cyplessen.r-universe.dev/scaleoverlap.
- The registry is the repository `cyplessen/cyplessen.r-universe.dev`
  (`packages.json`). It lists this repository without a branch, so R-universe
  builds the default branch about once an hour. What is on main is what users
  install: keep main in a state that passes `R CMD check`.
- R-universe holds only the latest build. A fixed version is installed from a
  tag (`pak::pak("cyplessen/scaleoverlap@v0.1.0")`), which is what the papers
  repository does.
- Between releases main carries a development version (x.y.z.9000), so that
  an installed copy of main is not mistaken for a release. After a release,
  set it on main with the first change to a file that goes into the built
  package. A change to a file in `.Rbuildignore` (this one, for example)
  leaves the version alone, so that R-universe keeps showing the release.
- The embedding check was built on the branch `dev` and merged into main by
  fast-forward on 2026-12-18. Keep `dev` and do not rewrite its history: its
  commit 6742ba4 is installed by fixed commit elsewhere.
- `cran-comments.md` and the list below stay for a later CRAN submission.

## Before CRAN (on hold since 2026-12-15, Yves decides)

1. Maintainer email: CRAN needs an address that receives mail. The GitHub
   no-reply address in DESCRIPTION will be rejected.
2. Licences of the instruments behind the example banks (content labels
   only, but check the commercial ones: BDI, HADS, BASIS-24, CMNI).
3. The repo must be public, otherwise the URLs in DESCRIPTION are 404.
4. Run win-builder and a Linux check, then fill in `cran-comments.md`.

## State of the code

The first version was written in a cloud session without R. On 2026-12-01 it
was run for the first time on Yves's Mac (R 4.4.2):

- [x] Documentation generated (`roxygen2::roxygenise()`; NAMESPACE and `man/`
      now come from roxygen2 8.0.0)
- [x] Tests run and passing: 270 expectations, 0 failures (2026-12-03)
- [x] `R CMD check --as-cran --no-manual`: 0 errors, 0 warnings, 3 notes
      (new submission and 404 on the GitHub URLs while the repo is private;
      "unable to verify current time"; no pandoc on this machine)
- [ ] `R CMD check` including the PDF manual. It fails on this Mac only
      because TinyTeX lacks `makeindex` and the Courier font
      (`tlmgr install makeindex courier`). The manual itself compiles.
- [x] `Rscript dev/render_figures.R` run and every figure looked at
- [x] `run_overlap_app()` opened and clicked through (both examples, an upload,
      unticking scales, every download as PNG, PDF and CSV)

devtools, usethis, rcmdcheck and pandoc are not installed on this Mac. Use
`roxygen2::roxygenise()`, `testthat::test_local()` and `R CMD build` /
`R CMD check` directly, or install devtools.

What changed when the code first ran:

- `stats` was dropped from Imports (never used). It is back since the
  embedding check, which uses `stats::cor()`, `stats::median()` and
  `stats::quantile()`.
- Radial plot: the limits follow where each label ends instead of the longest
  label on all sides, and the wedge padding went from 0.03 to 0.05.
- `theme_overlap()` stacks two legends instead of placing them side by side
  (the right one was cut off in the wellbeing matrix).
- App: `page_sidebar(fillable = FALSE)`. With the default the radial plot
  failed with "figure margins too large" in a small window.

On this Mac, building the vignettes needs
`RSTUDIO_PANDOC=/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools/aarch64`,
and `R CMD check` needs `LANG=en_US.UTF-8` (it fails on the locale without).

## Conventions (Yves's R house style)

- Don't be smart, be clear. Named intermediate steps over dense pipelines.
- snake_case everywhere. Functions are verbs.
- Comments say why, not what. Every analytic fork is marked with "Fork:" and
  names the alternative.
- One function, one job; no hidden globals. Every function testable on the toy
  bank.
- Figures: never bar charts. Our World in Data style: direct labels, hairline
  gridlines, title / subtitle / caption hierarchy. Text is never drawn in a
  series colour. One exception, off by default (Yves agreed 2026-12-15):
  `plot_coverage_radial(colour_scale_names = TRUE)` writes each scale name in
  the colour of its ring, because with many rings the names are hard to match
  to their rings by position. The two figures of the embedding check
  (`plot_label_against_content()`, `plot_overlap_against_wording()`) keep the
  rule: the headings of their lists are black and carry a small key (a short
  line, a point) in the colour of their pairs.
- The two figures of the embedding check do not take their colours from the
  palette. They use two colours of the cividis palette, as Figure 4 of Wulff
  and Mata (2025) does, and share them so that the two figures belong
  together.
- The palette in `R/plot_helpers.R` has twenty colours in a fixed order and is
  never recycled; past twenty groups colour is switched off. The first eight
  are the original ones and must not change. Yves decided this on 2026-12-02
  (nine masculinity scales in one colour looked bad), reversing his decision
  of the day before against a longer palette. The twelve added colours lean
  towards purple and magenta, because that is where room was left; several
  other weightings of the search gave the same. Some pairs among twenty are
  close, so labels carry identity and `highlight_scales()` stays the tool for
  a figure about a few scales.
- No renv, no targets.
- No new dependency without asking Yves first.
- Commit or push only when Yves asks. Small commits, one purpose each.
- Never open or list a folder named `sensitive`.

## Layout

- `R/item_bank.R`: the one data structure (a plain tibble, one row per
  item-domain link) and everything that reads it.
- `R/coverage.R`, `R/jaccard.R`, `R/summaries.R`: the numbers.
- `R/overlap_metrics.R`: `overlap_pairs()` and `overlap_matrix()`, the
  overlap with a choice of metric (Jaccard default, Dice, overlap
  coefficient, item-weighted Jaccard, chance-corrected z). Yves asked on
  2026-12-18 for the metric as an option with Jaccard as the default.
  `jaccard_pairs()` and `jaccard_matrix()` call them with the default and
  must keep giving exactly what they gave before (checked on 2026-12-18
  against the four banks of the papers: identical). Summaries name their
  columns after the metric (`mean_dice`, ...), never `mean_jaccard` for
  another metric. Dice is 2J / (1 + J): same order of pairs as Jaccard.
- `R/multiverse.R`, `R/plot_specification_curve.R`: `multiverse_overlap()`
  (codings as a list granularity -> consensus bank; metrics; `direct_only`;
  mean or median) for ONE set of scales (`scales`). Yves decided on
  2026-12-18 that only equally defensible paths of one question belong in
  the multiverse (Del Giudice and Gangestad, 2021): the set of scales is the
  question (another set is another call; leaving out one scale at a time is
  a separate check with `summarise_overlap()`); coders are not a choice
  (the consensus is analysed, coders go to `compare_codings()` in
  `R/compare_codings.R`); a coding into a few broad themes and the overlap
  coefficient answer other questions and are reported apart; Dice repeats
  Jaccard. The recommended metrics are Jaccard, item-weighted Jaccard and
  chance-corrected z; the function does not enforce this.
  `summarise_multiverse()` (per metric: main, median over specifications,
  middle 90%, `main_percentile`; `by` keeps choices apart; no pooling of
  values across metrics, which are on different scales),
  `summarise_sensitivity()` (one choice at a time),
  `summarise_pair_stability()` (ranks, pooled over metrics), the
  specification curve of one metric (drawn as one ggplot, the rows of
  choices placed below the curve on the same y axis, so no package for
  combining plots is needed) and `plot_multiverse_summary()` (all metrics,
  one panel each). Built on the branch `dev` on 2026-12-18, not yet on
  main.
- `R/plot_*.R`: the four figures. `R/plot_helpers.R`: palette, theme, ordering.
- `R/embedding_check.R`: `check_embedding()`, the check of the coding against
  the wording of the items. Plain R: it takes a matrix of embeddings.
- `R/embed_items.R`: `embed_items()` and `embed_labels()`, which make the
  embeddings. `embed_text()` in that file is the only function that calls
  Python (reticulate and the Python library sentence-transformers).
  reticulate is in Suggests. The tests replace `embed_text()` with a made-up
  model; the one test with the real model runs only with
  `SCALEOVERLAP_TEST_MODEL=true`, so the check workflow needs no Python.
  Yves agreed on 2026-12-18 to reticulate (>= 1.41.0) in Suggests and to
  `stats` back in Imports.
- `R/overlap_wording.R`, `R/plot_overlap_against_wording.R`: the Jaccard
  index of every pair of scales against the similarity of their wording (the
  table `scale_pairs` of `check_embedding()`), for banks in which all scales
  carry the same label. Written for a paper and kept the same as its figure
  (`paper/overlap_wording_figure.R` in the papers repository): a change to
  one is made in the other too.
- `R/label_content.R`, `R/plot_label_against_content.R`: label similarity
  against content similarity of every pair of scales, after Figure 4 of Wulff
  and Mata (2025). The figure was written for the papers and is kept the same
  as theirs (`paper/embedding_figure.R` in the papers repository). It follows
  the original and so does not look like the other figures: two axes in the
  middle, a list of names on each side (see Conventions for its colours).
- `R/app.R`: the Shiny app. It only calls exported functions.
- `inst/extdata/*.csv`: the example item banks, also the input format examples.
  Three banks: depression, depression_llm, wellbeing. The banks of the two
  papers in preparation (depression update, masculinity) were taken out on
  2026-12-14 before the CRAN submission, because CRAN archives every version
  for good and their coding still changes. They live in the papers
  repository and come back in a later release once a paper is out.
- `vignettes/multiverse.Rmd`: "Check how much the overlap depends on your
  choices" (which choices belong in a multiverse, metrics, the multiverse,
  one number for it, specification curve, nesting and broad themes reported
  apart, coders as a reliability check, another set of scales as another
  multiverse, leave one scale out, stable pairs), on the depression example
  bank with a second granularity (insomnia merged) and two made-up raters.
- `vignettes/`: "Get started" (`scaleoverlap.Rmd`), "Check the coding
  against the wording" (`embedding-check.Rmd`), "Run the language model from
  R" (`language-model.Rmd`: what the model is, how reticulate runs it, what
  the first call downloads, setup and troubleshooting; all code eval = FALSE)
  and "The example item banks" (`example-banks.Rmd`, what each bank holds and
  how it was coded). knitr and rmarkdown are in Suggests (Yves agreed
  2026-12-11). The embedding article runs on made-up vectors, because the
  example banks hold no wording and the check must build without Python; its
  workflow diagram is drawn with ggplot2 inside the article, so it needs no
  picture file. Its section 6 says which of the two figures fits which bank
  (labels against content needs labels that differ).
- `vignettes/articles/gallery.Rmd`: a website-only article (in
  `.Rbuildignore`, linked as "Gallery" in the navigation bar) with several
  examples of every figure. Its figures of the embedding check read the
  stored vectors in `dev/example_embeddings/`, by a path relative to the
  article (pkgdown knits in the article's folder). Yves asked on 2026-12-18
  for the home page to give a complete overview and for several examples of
  each plot.
- `dev/make_example_embeddings.R`: embeds the items and labels of the three
  example banks with `embed_items()` and `embed_labels()`
  (all-mpnet-base-v2) into `dev/example_embeddings/all-mpnet-base-v2.rds`.
  Run it by hand when the example banks change; it needs Python, which the
  workflows do not have. The banks hold content labels written by the coder,
  so these vectors show what the figures look like and are no test of the
  coding; every page that uses them says so.
- `_pkgdown.yml`, `.github/workflows/pkgdown.yaml`: the website, published to
  the branch gh-pages. GitHub Pages must be switched on (source: gh-pages)
  once the repo is public.
- `.github/workflows/check.yaml`: document + figures + R CMD check on push;
  commits generated files to main and logs to the branch `ci-output`.
- `dev/render_figures.R`: draws all README figures into `man/figures/`,
  among them the workflow diagram of the whole package (`workflow.png`, at
  the top of the README) and the two figures of the embedding check from the
  stored example vectors.
- `dev/make_logo.R`: draws the logo (hex sticker) into `man/figures/logo.png`.
  Yves chose the design on 2026-12-16: the radial figure in small, on white.
  Run it by hand; the check workflow does not run it, because the name is set
  in the font Inter, which the GitHub runner does not have. R-universe and
  pkgdown find the logo at that path by themselves. The built package does
  not contain it (`man/figures` is in `.Rbuildignore`), so the help pages do
  not show it.
- `pkgdown/favicon/`: the logo in the sizes browsers ask for. Made from
  `logo.png`; after a change of the logo make them again with
  `pkgdown::build_favicons(overwrite = TRUE)`.
- `CITATION.cff`, `.zenodo.json`: citation metadata for GitHub and Zenodo.
- `cran-comments.md`, `NEWS.md`: for the CRAN submission.
- `.claude/launch.json`: starts the app for the preview pane of Claude Code.
