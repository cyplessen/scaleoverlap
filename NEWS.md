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
