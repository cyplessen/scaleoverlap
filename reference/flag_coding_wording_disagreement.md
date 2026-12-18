# Mark the pairs of scales on which coding and wording disagree

Two kinds of pair are of interest. A pair that was coded alike (high
overlap) and is worded differently (low wording similarity) may share
domains that the two scales ask about in different words, or the coding
may have put items together that do not belong together. A pair that was
coded apart (low overlap) and is worded alike may share a format or a
language, or the coding may have split what belongs together. Neither is
an error by itself. Both are places to read the items of the two scales
side by side.

## Usage

``` r
flag_coding_wording_disagreement(
  pairs,
  overlap_cuts = NULL,
  wording_cuts = NULL,
  overlap_column = "jaccard",
  wording_column = "cosine_of_means"
)
```

## Arguments

- pairs:

  A data frame with one row per pair of scales that holds both measures:
  the table `scale_pairs` of
  [`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md).

- overlap_cuts, wording_cuts:

  Named vectors with `lower` and `upper`. A pair is high at or above
  `upper` and low at or below `lower`. `lower` has to be smaller than
  `upper`, so that no pair can be both. `NULL` uses thirds of the pairs,
  see
  [`find_tertile_cuts()`](https://cyplessen.github.io/scaleoverlap/reference/find_tertile_cuts.md).

- overlap_column:

  Name of the column with the coded overlap.

- wording_column:

  Name of the column with the similarity of the wording. The default is
  the cosine of the mean item vectors of the two scales;
  `"mean_best_match"` and `"mean_cosine"` are the two other summaries of
  [`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md).

## Value

`pairs` with the factor `disagreement`: "Coded alike, worded
differently", "Coded apart, worded alike" or "Neither".

## Details

Without cut points a pair counts as high on a measure in the top third
of the pairs and as low in the bottom third. The cut points are a
convention and not a test. If the two measures had nothing to do with
each other, a ninth of the pairs would fall into each of the two corners
by chance, so a count means little without that number next to it.

Fork: a pair counts as high or low by cut points, and a pair exactly on
a cut point counts as beyond it, as in
[`flag_jingle_jangle()`](https://cyplessen.github.io/scaleoverlap/reference/flag_jingle_jangle.md).
The alternative is the distance of a pair from a line fitted through all
pairs, which needs a model of how the two measures relate.

## See also

[`plot_overlap_against_wording()`](https://cyplessen.github.io/scaleoverlap/reference/plot_overlap_against_wording.md)
to draw the pairs.

## Examples

``` r
pairs <- data.frame(
  scale_a = c("A", "A", "B"),
  scale_b = c("B", "C", "C"),
  jaccard = c(0.6, 0.1, 0.6),
  cosine_of_means = c(0.3, 0.8, 0.8)
)
flag_coding_wording_disagreement(
  pairs,
  overlap_cuts = c(lower = 0.2, upper = 0.5),
  wording_cuts = c(lower = 0.4, upper = 0.7)
)
#>   scale_a scale_b jaccard cosine_of_means                    disagreement
#> 1       A       B     0.6             0.3 Coded alike, worded differently
#> 2       A       C     0.1             0.8       Coded apart, worded alike
#> 3       B       C     0.6             0.8                         Neither
```
