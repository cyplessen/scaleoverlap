# Pairwise Jaccard index between scales, one row per pair

The long form of the overlap: every pair of scales appears once,
together with the numbers the index is made of. If the bank has a
`construct` column, the result also says whether the two scales target
the same construct. That is the comparison of interest when scales with
different labels are suspected to measure overlapping content, or scales
with the same label different content.

## Usage

``` r
jaccard_pairs(bank, direct_only = FALSE)
```

## Arguments

- bank:

  An item bank with at least two scales, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- direct_only:

  If `TRUE`, only direct coverage counts. See
  [`coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_matrix.md).

## Value

A tibble with the columns `scale_a`, `scale_b`, `n_shared`, `n_union`,
`jaccard`, `construct_a`, `construct_b` and `same_construct` (`NA` when
the bank has no constructs).

## Examples

``` r
bank <- example_item_bank("depression")
jaccard_pairs(bank)
#> # A tibble: 28 × 8
#>    scale_a scale_b n_shared n_union jaccard construct_a construct_b
#>    <chr>   <chr>      <int>   <int>   <dbl> <chr>       <chr>      
#>  1 PHQ-9   BDI           17      26   0.654 NA          NA         
#>  2 PHQ-9   HRSD          12      28   0.429 NA          NA         
#>  3 PHQ-9   CES-D         10      29   0.345 NA          NA         
#>  4 PHQ-9   IDS           17      34   0.5   NA          NA         
#>  5 PHQ-9   QIDS          16      22   0.727 NA          NA         
#>  6 PHQ-9   MADRS          9      21   0.429 NA          NA         
#>  7 PHQ-9   SDS           11      30   0.367 NA          NA         
#>  8 BDI     HRSD          14      33   0.424 NA          NA         
#>  9 BDI     CES-D         12      34   0.353 NA          NA         
#> 10 BDI     IDS           20      38   0.526 NA          NA         
#> # ℹ 18 more rows
#> # ℹ 1 more variable: same_construct <lgl>

# Do scales of the same construct overlap more than scales of different ones?
wellbeing <- example_item_bank("wellbeing")
pairs <- jaccard_pairs(wellbeing)
tapply(pairs$jaccard, pairs$same_construct, mean)
#>      FALSE       TRUE 
#> 0.02718881 0.16065163 
```
