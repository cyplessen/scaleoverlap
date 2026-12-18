# scaleoverlap (development version)

* New: a choice of overlap metric. `overlap_pairs()` and `overlap_matrix()`
  compute the overlap of every pair of scales with the Jaccard index
  (default), the Dice coefficient, the overlap coefficient, an item-weighted
  Jaccard index or a chance-corrected z. `summarise_overlap()` and
  `summarise_scales()` gained the argument `metric`; their columns are named
  after it (`mean_dice`, ...). With the default every function gives exactly
  what it gave before; `jaccard_pairs()` and `jaccard_matrix()` stay as the
  short names of the default.
* New: a multiverse of content overlap. `multiverse_overlap()` crosses
  coding granularity, how compound items count, metric and the summary over
  pairs for one set of scales in its consensus coding, and returns one row
  per specification and one per pair and specification. Only choices whose
  alternatives are equally defensible answers to one question belong in it
  (Del Giudice and Gangestad, 2021): the set of scales is the question
  (another set is another call), and coders are not a choice.
  `summarise_multiverse()` gives per metric the median over all
  specifications with the interval of the middle 90%, next to the main
  specification and where it falls among them. `summarise_sensitivity()`
  keeps the specifications that change one choice at a time,
  `summarise_pair_stability()` counts how often each pair of scales is
  among the most or least overlapping (pooled over metrics, by rank),
  `plot_specification_curve()` draws the specification curve of one metric
  with the choices underneath, and `plot_multiverse_summary()` draws the
  curves of all metrics side by side.
* New: `compare_codings()`, the agreement of codings of the same items
  (raters with each other or with the consensus, a language model with the
  consensus): Cohen's kappa over item-domain links and over pairs of items,
  the latter also for codings into groups of their own.
* New article, `vignette("multiverse")`: which choices belong in a
  multiverse and which are reported apart, the five metrics, the
  multiverse, one number for it, the specification curve, nesting and
  broad themes, coders as a reliability check, another set of scales as
  another question, leaving out one scale at a time, and the stable
  pairs.

* New article, `vignette("language-model")`: what the sentence-embedding
  model is, how R runs it through reticulate, what the first call downloads
  and where it is stored, how to choose a model, use a Python of one's own or
  bring vectors made elsewhere, and what to do when it does not work.
* `vignette("embedding-check")` has a new section on which of its two figures
  fits which bank. `plot_label_against_content()` needs scales with different
  labels: when all scales carry one label, every pair has a label similarity
  of 1 and no pair can be a jingle or a jangle. `plot_overlap_against_wording()`
  works for every bank and is the figure for a family of scales with one
  label.
* Website: the home page gives an overview of everything the package does,
  with a diagram of the workflow and both figures of the embedding check. A
  new gallery (on the website only) shows every figure drawn from the example
  banks, the figures of the embedding check with vectors made by
  `all-mpnet-base-v2` from the content labels of the banks.

# scaleoverlap 0.2.0

* New: a check of the coding against the wording of the items.
  `check_embedding()` takes an item bank and one embedding per item and
  tests whether items coded to the same domain are closer in wording than
  items coded to different domains (AUC, mean cosine by relation, each scale
  left out in turn, similarity of wording against the Jaccard index for
  every pair of scales, coherence of each domain). It is plain R and takes
  embeddings made with any tool.
* New: `embed_items()` makes the embeddings from the `item_text` of a bank
  with a sentence-embedding model that runs on the user's computer, and
  `embed_labels()` does the same for the names of the constructs. Both need
  the package reticulate, which is suggested and not imported.
* New: `flag_coding_wording_disagreement()` and
  `plot_overlap_against_wording()` set the Jaccard index of every pair of
  scales against the similarity of their wording and name the pairs on which
  the two disagree. They read the table `scale_pairs` of `check_embedding()`,
  which gained the column `cosine_of_means`. `find_tertile_cuts()` returns
  the cut points both kinds of flag use by default.
* New article, `vignette("embedding-check")`: the workflow of the check as a
  diagram, worked through on the depression example bank with made-up
  vectors.
* New: `label_content_pairs()`, `flag_jingle_jangle()` and
  `plot_label_against_content()` compare how similar the labels of two scales
  are with how similar their items are, and draw the comparison after
  Figure 4 of Wulff and Mata (2025).
* `plot_coverage_radial()` has a new argument `colour_scale_names`. With
  `TRUE`, the name of each scale is written in the colour of the points on
  its ring, which helps to tell the rings apart in a figure with many
  scales. The default is `FALSE`: names stay black and existing figures do
  not change.
* The package has a logo: the radial coverage figure in small. It is shown in
  the README, on the website and on R-universe.
* The example banks `depression_update` and `masculinity` were taken out,
  because their coding still changes while the papers that use them are in
  preparation. They come back in a later release.
* `citation("scaleoverlap")` gives the DOI of the package on Zenodo.
* The package is published on R-universe:
  `install.packages("scaleoverlap", repos = c("https://cyplessen.r-universe.dev", "https://cloud.r-project.org"))`.

# scaleoverlap 0.1.0

First release.

* Item banks: `as_item_bank()`, `read_item_bank()`, `example_item_bank()` and
  `item_bank_template()`.
* Overlap statistics: `coverage_table()`, `coverage_matrix()`,
  `jaccard_pairs()`, `jaccard_matrix()`, `summarise_overlap()`,
  `summarise_scales()` and `summarise_domains()`.
* Figures: `plot_coverage_radial()`, `plot_coverage_matrix()`,
  `plot_jaccard_heatmap()` and `plot_scale_overlap()`.
* The palette has twenty colours in a fixed order, so up to twenty scales (or
  constructs) get a colour each. The first eight are the most distinct. Past
  twenty groups all points are drawn in one colour.
* `highlight_scales()` colours the scales a figure is about and draws the
  others in grey. The app offers the same as "Colour points by: Highlighted
  scales" and says why a figure is drawn in one colour.
* `run_overlap_app()` opens a Shiny app that gives access to the same functions
  without writing code.
* Example item banks: eight depression scales, seven of them with the coding
  published by Fried (2017); a pool of language-model-written depression
  items; and eight wellbeing scales.
* Two vignettes: "Get started with scaleoverlap" and "The example item banks",
  which describes what each example bank holds and how it was coded.
* A website built with pkgdown: https://cyplessen.github.io/scaleoverlap/.
