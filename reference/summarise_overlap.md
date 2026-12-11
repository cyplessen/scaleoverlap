# Summarise the overlap of the whole bank in one row

The headline numbers of a content analysis.

## Usage

``` r
summarise_overlap(bank, direct_only = FALSE)
```

## Arguments

- bank:

  An item bank with at least two scales, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- direct_only:

  If `TRUE`, only direct coverage counts. See
  [`coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_matrix.md).

## Value

A one-row tibble with `n_scales`, `n_items`, `n_domains`,
`mean_jaccard`, `min_jaccard`, `max_jaccard` (over all pairs of scales),
`n_domains_one_scale` (domains covered by a single scale) and
`n_domains_all_scales` (domains covered by every scale).

## Examples

``` r
bank <- example_item_bank("depression")
summarise_overlap(bank)
#> # A tibble: 1 × 8
#>   n_scales n_items n_domains mean_jaccard min_jaccard max_jaccard
#>      <int>   <int>     <int>        <dbl>       <dbl>       <dbl>
#> 1        8     143        52        0.434       0.256       0.727
#> # ℹ 2 more variables: n_domains_one_scale <int>, n_domains_all_scales <int>
```
