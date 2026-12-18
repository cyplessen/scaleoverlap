# Draw label similarity against content similarity for every pair of scales

The figure follows Figure 4 of Wulff and Mata (2025). Every pair of
scales is one line: it starts on the left axis at the similarity of the
two labels and ends on the right axis at the similarity of the content
of the two scales. A line that falls from high to low is a jingle
candidate (similar labels, dissimilar content), a line that rises from
low to high a jangle candidate (dissimilar labels, similar content).
Both kinds are coloured and named in a list, the jingle candidates on
the left and the jangle candidates on the right. All other pairs are
thin grey lines. The heading of a list is black, like all text of the
figure, and has a short line in the colour of its pairs beside it, which
is the key to the colours.

## Usage

``` r
plot_label_against_content(
  pairs,
  label_cuts = NULL,
  content_cuts = NULL,
  label_column = "label_similarity",
  content_column = "content_similarity",
  pair_names = NULL,
  label_axis_title = "Label\nsimilarity",
  content_axis_title = "Content\nsimilarity",
  jingle_subtitle = "Similar labels, dissimilar content",
  jangle_subtitle = "Dissimilar labels, similar content",
  n_names = 15,
  similarity_limits = c(0, 1),
  line_height = 0.045
)
```

## Arguments

- pairs:

  A data frame with one row per pair of scales, see
  [`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md).

- label_cuts, content_cuts:

  Named vectors with `lower` and `upper`, see
  [`flag_jingle_jangle()`](https://cyplessen.github.io/scaleoverlap/reference/flag_jingle_jangle.md).
  `NULL` uses thirds of the pairs.

- label_column, content_column:

  Names of the two similarity columns.

- pair_names:

  Character vector with the name of every pair, in the order of the rows
  of `pairs`. A name can have two lines. `NULL` writes the label in
  front of each scale, on two lines: "Mood (Scale A) -" and "Sleep
  (Scale B)". Where most scales carry the same label, pass shorter
  names, for example `paste(pairs$scale_a, "-", pairs$scale_b)`.

- label_axis_title, content_axis_title:

  Titles of the two axes.

- jingle_subtitle, jangle_subtitle:

  The line under the header of each list, which says in plain words what
  the candidates are.

- n_names:

  How many names each list writes out. The jingle candidates are listed
  from the least similar content, the jangle candidates from the most
  similar content. If there are more, the list ends with "and 12 more".

- similarity_limits:

  The range of both axes. Both axes have the same range, so that the
  slope of a line can be read.

- line_height:

  Height of one line of a list, in units of similarity. The default fits
  a figure about 4.6 inches high. Raise it when the lines of a list run
  into each other in a flatter figure.

## Value

A ggplot object. Text is 9, 8 and 7 points high, meant for a figure as
wide as a page (about 7.2 inches).

## Details

What differs from the original. Wulff and Mata have 105,111 pairs and
name a selection of them; an item bank has a few dozen pairs. (1) The
coloured bars on the two axes show where the pairs lie that count as
similar and as dissimilar (their figure has brackets for this). A pair
is coloured when its line starts and ends in bars of the same colour.
(2) Each list says how many candidates there are. (3) Their second
colour, a light beige, is darkened, because a line needs a contrast of
3:1 against white to be seen in print.

The pairs are marked by
[`flag_jingle_jangle()`](https://cyplessen.github.io/scaleoverlap/reference/flag_jingle_jangle.md)
with the cut points given here, so that the bars and the colours of the
lines cannot disagree.

## References

Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
taxonomic incommensurability in psychological measurement. *Nature Human
Behaviour, 9*(5), 944-954.
[doi:10.1038/s41562-024-02089-y](https://doi.org/10.1038/s41562-024-02089-y)

## Examples

``` r
# Six pairs of four scales with made-up similarities.
pairs <- data.frame(
  scale_a = c("A", "A", "A", "B", "B", "C"),
  scale_b = c("B", "C", "D", "C", "D", "D"),
  label_a = c("Mood", "Mood", "Mood", "Affect", "Affect", "Sleep"),
  label_b = c("Affect", "Sleep", "Rest", "Sleep", "Rest", "Rest"),
  label_similarity = c(0.9, 0.1, 0.2, 0.5, 0.3, 0.8),
  content_similarity = c(0.1, 0.9, 0.8, 0.5, 0.4, 0.9)
)
plot_label_against_content(
  pairs,
  label_cuts = c(lower = 0.3, upper = 0.7),
  content_cuts = c(lower = 0.3, upper = 0.7)
)
```
