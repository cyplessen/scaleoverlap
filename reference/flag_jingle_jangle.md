# Mark the pairs of scales whose labels and content disagree

A jingle candidate has similar labels and dissimilar content. A jangle
candidate has dissimilar labels and similar content. They are
candidates: whether two scales really measure different things under one
name is settled by reading their items, not by this rule.

## Usage

``` r
flag_jingle_jangle(
  pairs,
  label_cuts = NULL,
  content_cuts = NULL,
  label_column = "label_similarity",
  content_column = "content_similarity"
)
```

## Arguments

- pairs:

  A data frame with one row per pair of scales, see
  [`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md).

- label_cuts, content_cuts:

  Named vectors with `lower` and `upper`. A pair is similar at or above
  `upper` and dissimilar at or below `lower`. `lower` has to be smaller
  than `upper`, so that no pair can be both. `NULL` uses thirds of the
  pairs, see
  [`find_tertile_cuts()`](https://cyplessen.github.io/scaleoverlap/reference/find_tertile_cuts.md).

- label_column, content_column:

  Names of the two similarity columns. Any measure of how close two
  scales are in content can be used, for example the Jaccard index of
  [`jaccard_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_pairs.md).

## Value

`pairs` with the factor `candidate`: "Jingle candidate", "Jangle
candidate" or "Neither".

## Details

Without cut points a pair counts as similar in the top third of the
pairs and as dissimilar in the bottom third. The cut points are a
convention and not a test. Wulff and Mata (2025) use the 80th and the
99th percentile of more than 100,000 pairs; with the few dozen pairs of
one item bank the 99th percentile is a single pair, so their numbers
cannot be carried over. Set the cut points by hand when thirds make no
sense, for example when most scales carry the same label: then "similar"
is the same label.

## Examples

``` r
pairs <- data.frame(
  label_similarity = c(0.9, 0.1, 0.5),
  content_similarity = c(0.2, 0.8, 0.5)
)
flag_jingle_jangle(
  pairs,
  label_cuts = c(lower = 0.3, upper = 0.7),
  content_cuts = c(lower = 0.3, upper = 0.7)
)
#>   label_similarity content_similarity        candidate
#> 1              0.9                0.2 Jingle candidate
#> 2              0.1                0.8 Jangle candidate
#> 3              0.5                0.5          Neither
```
