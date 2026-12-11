# Summarise each scale

Summarise each scale

## Usage

``` r
summarise_scales(bank, direct_only = FALSE)
```

## Arguments

- bank:

  An item bank with at least two scales, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- direct_only:

  If `TRUE`, only direct coverage counts. See
  [`coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_matrix.md).

## Value

A tibble with one row per scale and the columns `scale`, `construct`,
`n_items`, `n_domains` (domains the scale covers), `n_unique_domains`
(domains no other scale in the bank covers) and `mean_jaccard` (mean
Jaccard index with all other scales).

## Examples

``` r
bank <- example_item_bank("depression")
summarise_scales(bank)
#> # A tibble: 8 × 6
#>   scale construct n_items n_domains n_unique_domains mean_jaccard
#>   <fct> <chr>       <int>     <int>            <int>        <dbl>
#> 1 PHQ-9 NA              9        18                0        0.493
#> 2 BDI   NA             21        25                3        0.491
#> 3 HRSD  NA             17        22                2        0.421
#> 4 CES-D NA             20        21                7        0.315
#> 5 IDS   NA             30        33                5        0.466
#> 6 QIDS  NA             16        20                0        0.507
#> 7 MADRS NA             10        12                2        0.358
#> 8 SDS   NA             20        23                2        0.421
```
