# Changelog

## scaleoverlap (development version)

- New article,
  [`vignette("language-model")`](https://cyplessen.github.io/scaleoverlap/articles/language-model.md):
  what the sentence-embedding model is, how R runs it through
  reticulate, what the first call downloads and where it is stored, how
  to choose a model, use a Python of one’s own or bring vectors made
  elsewhere, and what to do when it does not work.
- [`vignette("embedding-check")`](https://cyplessen.github.io/scaleoverlap/articles/embedding-check.md)
  has a new section on which of its two figures fits which bank.
  [`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md)
  needs scales with different labels: when all scales carry one label,
  every pair has a label similarity of 1 and no pair can be a jingle or
  a jangle.
  [`plot_overlap_against_wording()`](https://cyplessen.github.io/scaleoverlap/reference/plot_overlap_against_wording.md)
  works for every bank and is the figure for a family of scales with one
  label.
- Website: the home page gives an overview of everything the package
  does, with a diagram of the workflow and both figures of the embedding
  check. A new gallery (on the website only) shows every figure drawn
  from the example banks, the figures of the embedding check with
  vectors made by `all-mpnet-base-v2` from the content labels of the
  banks.

## scaleoverlap 0.2.0

- New: a check of the coding against the wording of the items.
  [`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md)
  takes an item bank and one embedding per item and tests whether items
  coded to the same domain are closer in wording than items coded to
  different domains (AUC, mean cosine by relation, each scale left out
  in turn, similarity of wording against the Jaccard index for every
  pair of scales, coherence of each domain). It is plain R and takes
  embeddings made with any tool.
- New:
  [`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
  makes the embeddings from the `item_text` of a bank with a
  sentence-embedding model that runs on the user’s computer, and
  [`embed_labels()`](https://cyplessen.github.io/scaleoverlap/reference/embed_labels.md)
  does the same for the names of the constructs. Both need the package
  reticulate, which is suggested and not imported.
- New:
  [`flag_coding_wording_disagreement()`](https://cyplessen.github.io/scaleoverlap/reference/flag_coding_wording_disagreement.md)
  and
  [`plot_overlap_against_wording()`](https://cyplessen.github.io/scaleoverlap/reference/plot_overlap_against_wording.md)
  set the Jaccard index of every pair of scales against the similarity
  of their wording and name the pairs on which the two disagree. They
  read the table `scale_pairs` of
  [`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md),
  which gained the column `cosine_of_means`.
  [`find_tertile_cuts()`](https://cyplessen.github.io/scaleoverlap/reference/find_tertile_cuts.md)
  returns the cut points both kinds of flag use by default.
- New article,
  [`vignette("embedding-check")`](https://cyplessen.github.io/scaleoverlap/articles/embedding-check.md):
  the workflow of the check as a diagram, worked through on the
  depression example bank with made-up vectors.
- New:
  [`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md),
  [`flag_jingle_jangle()`](https://cyplessen.github.io/scaleoverlap/reference/flag_jingle_jangle.md)
  and
  [`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md)
  compare how similar the labels of two scales are with how similar
  their items are, and draw the comparison after Figure 4 of Wulff and
  Mata (2025).
- [`plot_coverage_radial()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_radial.md)
  has a new argument `colour_scale_names`. With `TRUE`, the name of each
  scale is written in the colour of the points on its ring, which helps
  to tell the rings apart in a figure with many scales. The default is
  `FALSE`: names stay black and existing figures do not change.
- The package has a logo: the radial coverage figure in small. It is
  shown in the README, on the website and on R-universe.
- The example banks `depression_update` and `masculinity` were taken
  out, because their coding still changes while the papers that use them
  are in preparation. They come back in a later release.
- `citation("scaleoverlap")` gives the DOI of the package on Zenodo.
- The package is published on R-universe:
  `install.packages("scaleoverlap", repos = c("https://cyplessen.r-universe.dev", "https://cloud.r-project.org"))`.

## scaleoverlap 0.1.0

First release.

- Item banks:
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md),
  [`read_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/read_item_bank.md),
  [`example_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/example_item_bank.md)
  and
  [`item_bank_template()`](https://cyplessen.github.io/scaleoverlap/reference/item_bank_template.md).
- Overlap statistics:
  [`coverage_table()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_table.md),
  [`coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_matrix.md),
  [`jaccard_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_pairs.md),
  [`jaccard_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_matrix.md),
  [`summarise_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_overlap.md),
  [`summarise_scales()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_scales.md)
  and
  [`summarise_domains()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_domains.md).
- Figures:
  [`plot_coverage_radial()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_radial.md),
  [`plot_coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_matrix.md),
  [`plot_jaccard_heatmap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_jaccard_heatmap.md)
  and
  [`plot_scale_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_scale_overlap.md).
- The palette has twenty colours in a fixed order, so up to twenty
  scales (or constructs) get a colour each. The first eight are the most
  distinct. Past twenty groups all points are drawn in one colour.
- [`highlight_scales()`](https://cyplessen.github.io/scaleoverlap/reference/highlight_scales.md)
  colours the scales a figure is about and draws the others in grey. The
  app offers the same as “Colour points by: Highlighted scales” and says
  why a figure is drawn in one colour.
- [`run_overlap_app()`](https://cyplessen.github.io/scaleoverlap/reference/run_overlap_app.md)
  opens a Shiny app that gives access to the same functions without
  writing code.
- Example item banks: eight depression scales, seven of them with the
  coding published by Fried (2017); a pool of language-model-written
  depression items; and eight wellbeing scales.
- Two vignettes: “Get started with scaleoverlap” and “The example item
  banks”, which describes what each example bank holds and how it was
  coded.
- A website built with pkgdown:
  <https://cyplessen.github.io/scaleoverlap/>.
