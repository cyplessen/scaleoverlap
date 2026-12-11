# Pairwise Jaccard index between scales, as a matrix

Pairwise Jaccard index between scales, as a matrix

## Usage

``` r
jaccard_matrix(bank, direct_only = FALSE)
```

## Arguments

- bank:

  An item bank with at least two scales, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- direct_only:

  If `TRUE`, only direct coverage counts. See
  [`coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_matrix.md).

## Value

A symmetric numeric matrix with one row and one column per scale. The
diagonal is 1: a scale shares all of its content with itself.

## Examples

``` r
bank <- example_item_bank("depression")
round(jaccard_matrix(bank), 2)
#>       PHQ-9  BDI HRSD CES-D  IDS QIDS MADRS  SDS
#> PHQ-9  1.00 0.65 0.43  0.34 0.50 0.73  0.43 0.37
#> BDI    0.65 1.00 0.42  0.35 0.53 0.61  0.37 0.50
#> HRSD   0.43 0.42 1.00  0.26 0.57 0.50  0.31 0.45
#> CES-D  0.34 0.35 0.26  1.00 0.26 0.28  0.38 0.33
#> IDS    0.50 0.53 0.57  0.26 1.00 0.61  0.29 0.51
#> QIDS   0.73 0.61 0.50  0.28 0.61 1.00  0.39 0.43
#> MADRS  0.43 0.37 0.31  0.38 0.29 0.39  1.00 0.35
#> SDS    0.37 0.50 0.45  0.33 0.51 0.43  0.35 1.00
```
