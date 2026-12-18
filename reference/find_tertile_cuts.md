# Find the cut points that split the pairs of scales into thirds

[`flag_jingle_jangle()`](https://cyplessen.github.io/scaleoverlap/reference/flag_jingle_jangle.md)
and
[`flag_coding_wording_disagreement()`](https://cyplessen.github.io/scaleoverlap/reference/flag_coding_wording_disagreement.md)
call a pair of scales high on a measure in the top third of the pairs
and low in the bottom third, unless they are given other cut points.
This function returns those cut points, so that they can be reported, or
changed and passed on.

## Usage

``` r
find_tertile_cuts(values)
```

## Arguments

- values:

  Numeric vector with one value per pair of scales, for example a column
  of
  [`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md)
  or of the table `scale_pairs` of
  [`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md).

## Value

A named vector: `lower` (a third of the values lie at or below it) and
`upper` (a third lie at or above it).

## Details

Fork: thirds. The alternatives are other quantiles, or the cosine values
of Wulff and Mata (2025), which belong to their model and their pool of
scales.

## Examples

``` r
find_tertile_cuts(c(0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7))
#> lower upper 
#>   0.3   0.5 
```
