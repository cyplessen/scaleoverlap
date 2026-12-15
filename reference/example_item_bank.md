# Load one of the example item banks

Three coded item banks ship with the package as CSV files, so that they
double as examples of the input format.

## Usage

``` r
example_item_bank(name = c("depression", "depression_llm", "wellbeing"))
```

## Arguments

- name:

  Which bank to load.

## Value

An item bank, see
[`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

## Details

- `"depression"`: eight depression scales (PHQ-9, BDI-II, HRSD, CES-D,
  IDS, QIDS, MADRS, SDS) coded to symptoms. For the seven scales
  analysed by Fried (2017), the symptoms each scale covers are those of
  the coding published with that paper.

- `"depression_llm"`: a pool of 25 language-model-written depression
  items, coded the same way. Bind it to the depression bank to see how a
  new item pool compares with established scales.

- `"wellbeing"`: eight scales of life satisfaction, happiness,
  wellbeing, meaning, psychological richness and openness. This one has
  a `construct` column.

With the exception named above, the codings are illustrative. They were
prepared for this package and are not a published content analysis. The
link between a single item and a symptom is always ours, also for the
scales of Fried (2017), whose coding is published per scale. The
`item_text` column never holds the original wording of an instrument:
the depression and wellbeing banks have short content labels. Check
codings and item lists against the original instruments before using
them in a paper. What each bank holds and how it was coded:
[`vignette("example-banks")`](https://cyplessen.github.io/scaleoverlap/articles/example-banks.md).

## Examples

``` r
depression <- example_item_bank("depression")
summarise_overlap(depression)
#> # A tibble: 1 × 8
#>   n_scales n_items n_domains mean_jaccard min_jaccard max_jaccard
#>      <int>   <int>     <int>        <dbl>       <dbl>       <dbl>
#> 1        8     143        52        0.434       0.256       0.727
#> # ℹ 2 more variables: n_domains_one_scale <int>, n_domains_all_scales <int>
```
