# Package index

## Item banks

Read, build and load the one data structure of the package.

- [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md)
  : Bring an item bank into the standard format
- [`read_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/read_item_bank.md)
  : Read an item bank from a CSV file
- [`item_bank_template()`](https://cyplessen.github.io/scaleoverlap/reference/item_bank_template.md)
  : A small template that shows the input format
- [`example_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/example_item_bank.md)
  : Load one of the example item banks

## Overlap statistics

- [`coverage_table()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_table.md)
  : Which scale covers which domain
- [`coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_matrix.md)
  : Coverage as a domain-by-scale matrix
- [`jaccard_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_pairs.md)
  : Pairwise Jaccard index between scales, one row per pair
- [`jaccard_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_matrix.md)
  : Pairwise Jaccard index between scales, as a matrix
- [`summarise_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_overlap.md)
  : Summarise the overlap of the whole bank in one row
- [`summarise_scales()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_scales.md)
  : Summarise each scale
- [`summarise_domains()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_domains.md)
  : Summarise each domain

## Figures

- [`plot_coverage_radial()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_radial.md)
  : Radial plot of which scale covers which content domain
- [`plot_coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_matrix.md)
  : Dot matrix of which scale covers which content domain
- [`plot_jaccard_heatmap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_jaccard_heatmap.md)
  : Heat map of the pairwise Jaccard index
- [`plot_scale_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_scale_overlap.md)
  : Dot plot of how much each scale overlaps with the others
- [`highlight_scales()`](https://cyplessen.github.io/scaleoverlap/reference/highlight_scales.md)
  : Colour a few scales and draw the others in grey
- [`suggest_matrix_height()`](https://cyplessen.github.io/scaleoverlap/reference/suggest_matrix_height.md)
  : Height that suits a coverage matrix

## Check the coding against the wording

Compare the coding with a sentence-embedding model that reads the
wording of the items without knowing the coding.

- [`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
  : Turn the wording of the items into embeddings
- [`embed_labels()`](https://cyplessen.github.io/scaleoverlap/reference/embed_labels.md)
  : Turn the labels of the scales into embeddings
- [`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md)
  : Check a coding against the semantic similarity of the item wording
- [`flag_coding_wording_disagreement()`](https://cyplessen.github.io/scaleoverlap/reference/flag_coding_wording_disagreement.md)
  : Mark the pairs of scales on which coding and wording disagree
- [`plot_overlap_against_wording()`](https://cyplessen.github.io/scaleoverlap/reference/plot_overlap_against_wording.md)
  : Draw coded overlap against wording similarity for every pair of
  scales
- [`find_tertile_cuts()`](https://cyplessen.github.io/scaleoverlap/reference/find_tertile_cuts.md)
  : Find the cut points that split the pairs of scales into thirds
- [`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md)
  : Compare the labels of scales with the content of their items
- [`flag_jingle_jangle()`](https://cyplessen.github.io/scaleoverlap/reference/flag_jingle_jangle.md)
  : Mark the pairs of scales whose labels and content disagree
- [`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md)
  : Draw label similarity against content similarity for every pair of
  scales

## App

- [`run_overlap_app()`](https://cyplessen.github.io/scaleoverlap/reference/run_overlap_app.md)
  : Open the scale overlap app

## Package

- [`scaleoverlap`](https://cyplessen.github.io/scaleoverlap/reference/scaleoverlap-package.md)
  [`scaleoverlap-package`](https://cyplessen.github.io/scaleoverlap/reference/scaleoverlap-package.md)
  : scaleoverlap: content overlap between measurement scales
