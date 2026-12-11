# Load one of the example item banks

Five coded item banks ship with the package as CSV files, so that they
double as examples of the input format.

## Usage

``` r
example_item_bank(
  name = c("depression", "depression_update", "depression_llm", "wellbeing",
    "masculinity")
)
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

- `"depression_update"`: the same eight scales plus the PROMIS
  Depression item bank (28 items), the Male Depression Risk Scale
  (MDRS-22), the Gotland Male Depression Scale (GMDS) and seven further
  self-report scales used as outcomes in trials of psychotherapy (Miguel
  et al., 2025): the Beck Depression Inventory of 1961 (BDI-I), the
  Geriatric Depression Scale (GDS), the Edinburgh Postnatal Depression
  Scale (EPDS) and the depression scales of the SCL-90, the HADS, the
  IDAS and the BASIS-24. Eighteen scales in all. The `construct` column
  separates the two male-specific scales ("Male-typical depression")
  from the other sixteen ("Depression").

- `"depression_llm"`: a pool of 25 language-model-written depression
  items, coded the same way. Bind it to the depression bank to see how a
  new item pool compares with established scales.

- `"wellbeing"`: eight scales of life satisfaction, happiness,
  wellbeing, meaning, psychological richness and openness. This one has
  a `construct` column.

- `"masculinity"`: nine scales used in research on traditional
  masculinity ideology: the CMNI-30, the MRNI-SF, the GRCS-SF, the
  Gender Role Discrepancy Stress scale (GRDS), the four-item Precarious
  Manhood Beliefs scale (PMB), the Masculine Sexual Entitlement Norms
  scale (MSEN-25), the Man Box Scale, the Toxic Masculinity Scale
  (TMS-28) and the Gender Equitable Men Scale (GEM). The `construct`
  column holds what each scale names as its construct.

With the exception named above, the codings are illustrative. They were
prepared for this package and are not a published content analysis. The
link between a single item and a symptom is always ours, also for the
scales of Fried (2017), whose coding is published per scale. The
`item_text` column never holds the original wording of an instrument:
the depression, masculinity and wellbeing banks have short content
labels. Check codings and item lists against the original instruments
before using them in a paper. What each bank holds and how it was coded:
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
