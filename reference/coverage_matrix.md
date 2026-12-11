# Coverage as a domain-by-scale matrix

The same information as
[`coverage_table()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_table.md),
arranged as a logical matrix. This is the form the Jaccard index is
computed from.

## Usage

``` r
coverage_matrix(bank, direct_only = FALSE)
```

## Arguments

- bank:

  An item bank, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- direct_only:

  If `TRUE`, only direct coverage counts. The default `FALSE` counts
  direct and indirect coverage alike, as in Fried (2017).

## Value

A logical matrix with one row per domain and one column per scale.
`TRUE` means the scale covers the domain.

## Examples

``` r
bank <- example_item_bank("depression")
coverage_matrix(bank)[1:5, ]
#>                PHQ-9  BDI  HRSD CES-D  IDS  QIDS MADRS   SDS
#> Interest loss   TRUE TRUE  TRUE FALSE TRUE  TRUE FALSE FALSE
#> Pleasure loss   TRUE TRUE  TRUE  TRUE TRUE  TRUE FALSE  TRUE
#> Sad mood        TRUE TRUE  TRUE  TRUE TRUE  TRUE  TRUE  TRUE
#> Pessimism       TRUE TRUE FALSE  TRUE TRUE FALSE  TRUE  TRUE
#> Early insomnia  TRUE TRUE  TRUE  TRUE TRUE  TRUE  TRUE  TRUE
```
