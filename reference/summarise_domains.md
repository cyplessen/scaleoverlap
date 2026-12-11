# Summarise each domain

Summarise each domain

## Usage

``` r
summarise_domains(bank)
```

## Arguments

- bank:

  An item bank, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

## Value

A tibble with one row per domain, sorted from the most to the least
widely covered, with the columns `domain`, `n_scales` (scales that cover
the domain), `n_direct` (scales that cover it directly), `n_items` and
`scales` (the names of the covering scales, comma-separated).

## Examples

``` r
bank <- example_item_bank("depression")
summarise_domains(bank)
#> # A tibble: 52 × 5
#>    domain            n_scales n_direct n_items scales                           
#>    <chr>                <int>    <int>   <int> <chr>                            
#>  1 Sad mood                 8        7      11 PHQ-9, BDI, HRSD, CES-D, IDS, QI…
#>  2 Appetite decrease        8        3       8 PHQ-9, BDI, HRSD, CES-D, IDS, QI…
#>  3 Early insomnia           8        2       8 PHQ-9, BDI, HRSD, CES-D, IDS, QI…
#>  4 Fatigue                  8        2       8 PHQ-9, BDI, HRSD, CES-D, IDS, QI…
#>  5 Middle insomnia          8        2       8 PHQ-9, BDI, HRSD, CES-D, IDS, QI…
#>  6 Suicidal ideation        7        7       7 PHQ-9, BDI, HRSD, IDS, QIDS, MAD…
#>  7 Concentration            7        5       7 PHQ-9, BDI, CES-D, IDS, QIDS, MA…
#>  8 Pleasure loss            7        4       7 PHQ-9, BDI, HRSD, CES-D, IDS, QI…
#>  9 Late insomnia            7        2       7 BDI, HRSD, CES-D, IDS, QIDS, MAD…
#> 10 Energy loss              7        1       7 PHQ-9, BDI, HRSD, CES-D, IDS, QI…
#> # ℹ 42 more rows
```
