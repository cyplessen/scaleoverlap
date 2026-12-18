# Draw coded overlap against wording similarity for every pair of scales

One point per pair of scales: across, how much coded content the two
scales share; up, how similar their wording is. The two corners where
the measures disagree are shaded. Their pairs are drawn in colour, and
with their own shape, so that the figure also reads in grey print, and
they are named in two lists beside the panel. The upper list belongs to
the upper left corner, the lower list to the lower right corner. The
heading of a list is black, like all text of the figure, and starts with
a point of the shape and colour of its pairs, which is the key to the
colours and shapes.

## Usage

``` r
plot_overlap_against_wording(
  pairs,
  overlap_cuts = NULL,
  wording_cuts = NULL,
  overlap_column = "jaccard",
  wording_column = "cosine_of_means",
  pair_names = NULL,
  overlap_axis_title = "Coded overlap (Jaccard index)",
  wording_axis_title = "Wording similarity",
  n_names = 12,
  line_height = 0.048,
  list_margin = 185
)
```

## Arguments

- pairs:

  A data frame with one row per pair of scales that holds both measures:
  the table `scale_pairs` of
  [`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md).

- overlap_cuts, wording_cuts:

  Named vectors with `lower` and `upper`, see
  [`flag_coding_wording_disagreement()`](https://cyplessen.github.io/scaleoverlap/reference/flag_coding_wording_disagreement.md).
  `NULL` uses thirds of the pairs.

- overlap_column, wording_column:

  Names of the two columns.

- pair_names:

  Character vector with the name of every pair, in the order of the rows
  of `pairs`. `NULL` writes the two scales: "Scale A - Scale B".

- overlap_axis_title, wording_axis_title:

  Titles of the two axes.

- n_names:

  How many pairs a list names at most. The upper list starts with the
  most similar wording, the lower list with the least similar. If there
  are more pairs, the list ends with "and 3 more".

- line_height:

  Height of one line of a list, as a share of the height of the panel.
  The default fits a figure about 4.6 inches high.

- list_margin:

  Width of the space for the lists to the right of the panel, in points
  (72 points are one inch).

## Value

A ggplot object. Text is 9, 8 and 7 points high, meant for a figure as
wide as a page (about 7.2 inches) and 4.6 inches high.

## Details

The pairs are marked by
[`flag_coding_wording_disagreement()`](https://cyplessen.github.io/scaleoverlap/reference/flag_coding_wording_disagreement.md)
with the cut points given here, so that the shaded corners and the
colours of the points cannot disagree.

Use this figure when the scales of a bank (nearly) all carry the same
label. Where the labels differ,
[`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md)
shows whether scales with similar names ask about similar things.

Fork: the names stand in lists and are not tied to their points by
lines. The points of a corner lie close together, so lines would cross
and names at the points would overlap. The alternative is a label at
every point with the package ggrepel, which would be a new dependency.

## Examples

``` r
# Six pairs of four scales with made-up values. With a coded bank and
# embeddings, the table comes from check_embedding(bank, embeddings)$scale_pairs.
pairs <- data.frame(
  scale_a = c("A", "A", "B", "A", "B", "C"),
  scale_b = c("B", "C", "C", "D", "D", "D"),
  jaccard = c(0.6, 0.1, 0.6, 0.1, 0.3, 0.4),
  cosine_of_means = c(0.3, 0.8, 0.8, 0.3, 0.5, 0.6)
)
plot_overlap_against_wording(
  pairs,
  overlap_cuts = c(lower = 0.2, upper = 0.5),
  wording_cuts = c(lower = 0.4, upper = 0.7)
)
```
