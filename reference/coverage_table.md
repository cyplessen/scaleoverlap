# Which scale covers which domain

Collapses the item bank to one row per scale and domain. A scale covers
a domain directly as soon as one of its items measures the domain
directly; otherwise the coverage is indirect.

## Usage

``` r
coverage_table(bank)
```

## Arguments

- bank:

  An item bank, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

## Value

A tibble with one row per covered scale-domain combination and the
columns `scale`, `construct`, `domain`, `n_items` (number of items of
the scale that touch the domain), `direct` (logical) and `coverage` (a
factor with the levels `"direct"` and `"indirect"`). Combinations a
scale does not cover have no row.

## Examples

``` r
bank <- example_item_bank("depression")
coverage_table(bank)
#> # A tibble: 174 × 6
#>    scale construct domain            n_items direct coverage
#>    <fct> <chr>     <chr>               <int> <lgl>  <fct>   
#>  1 PHQ-9 NA        Agitation               1 FALSE  indirect
#>  2 PHQ-9 NA        Appetite decrease       1 FALSE  indirect
#>  3 PHQ-9 NA        Appetite increase       1 FALSE  indirect
#>  4 PHQ-9 NA        Concentration           1 TRUE   direct  
#>  5 PHQ-9 NA        Early insomnia          1 FALSE  indirect
#>  6 PHQ-9 NA        Energy loss             1 FALSE  indirect
#>  7 PHQ-9 NA        Fatigue                 1 FALSE  indirect
#>  8 PHQ-9 NA        Guilt                   1 FALSE  indirect
#>  9 PHQ-9 NA        Hypersomnia             1 FALSE  indirect
#> 10 PHQ-9 NA        Interest loss           1 FALSE  indirect
#> # ℹ 164 more rows
```
