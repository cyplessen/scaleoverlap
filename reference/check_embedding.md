# Check a coding against the semantic similarity of the item wording

Coding items to content domains is a judgement. This function holds the
coding against a measure that is not: the similarity of the item wording
as a sentence-embedding model sees it. If the coding follows the meaning
of the items, two items coded to the same domain are more similar than
two items coded to different domains. The approach follows Wulff and
Mata (2025).

## Usage

``` r
check_embedding(
  bank,
  embeddings,
  theme_bank = NULL,
  language = NULL,
  same_language_only = FALSE,
  min_pairs = 3
)
```

## Arguments

- bank:

  An item bank with at least two scales, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).
  Item ids must be unique across scales, because they link the items to
  their embeddings.

- embeddings:

  A numeric matrix with one row per item and one column per dimension of
  the embedding. The row names are the item ids. Make it with
  [`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
  or with any other tool. Items of the bank without a row are left out
  of the check, with a message; rows that belong to no item of the bank
  are ignored.

- theme_bank:

  Optional. The same items coded to broader themes, as an item bank. A
  theme groups several domains, so two items that share a domain must
  also share a theme. With it, the check also says whether the themes
  follow the wording, and whether the domains carry meaning beyond the
  themes.

- language:

  Optional. The language of the wording of each item: a character vector
  named with the item ids. Only needed when the bank holds wording in
  more than one language.

- same_language_only:

  If `TRUE`, only pairs of items in the same language enter the check.
  Across languages similarities are lower throughout, which could hide
  or produce a pattern. Needs `language`.

- min_pairs:

  Domains with fewer pairs of items are left out of `domains`, because a
  mean of one or two pairs says little.

## Value

A list of tibbles:

- `overview`: one row. `n_scales`, `n_items` and `n_item_pairs` say what
  the check covers. `auc_domain` compares the pairs in the same domain
  with all other pairs. `auc_theme` compares the pairs in the same theme
  with the pairs in different themes. `auc_domain_within_theme`
  compares, among the pairs in the same theme, those in the same domain
  with those in different domains. `auc_within_scale_pairs` is
  `auc_domain` computed within pairs of scales (see above).
  `auc_without_one_scale_min` and `auc_without_one_scale_max` are the
  range of `leave_one_scale_out`. The theme columns are `NA` without
  `theme_bank`.

- `similarity`: one row per level of the coding (same domain; same theme
  but different domain; different theme) with `n_pairs`, `mean_cosine`
  and `median_cosine`.

- `leave_one_scale_out`: one row per scale, with `auc_domain` computed
  without the pairs that involve the scale.

- `scale_pairs`: one row per pair of scales, with three summaries of how
  close the two scales are in wording, next to their Jaccard index
  (`jaccard`, and `jaccard_theme` with `theme_bank`). `mean_cosine` is
  the mean over all pairs of their items. `mean_best_match` is closer to
  the logic of content overlap: for every item of either scale the most
  similar item of the other scale is found, and these best similarities
  are averaged. `cosine_of_means` treats each scale as a whole: the item
  vectors of a scale are averaged, and the two mean vectors are
  compared. It is the scale similarity of Wulff and Mata (2025) and the
  `content_similarity` of
  [`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md).

- `scale_level`: one row per level of the coding, with the Spearman
  correlation of the Jaccard index with `mean_best_match`
  (`cor_best_match`), with `mean_cosine` (`cor_mean_cosine`) and with
  `cosine_of_means` (`cor_cosine_of_means`) over the pairs of scales. Do
  scales that share more domains also have items that are closer in
  wording?

- `domains`: one row per domain, least similar first, with the mean
  cosine of the pairs of items inside the domain. A domain whose items
  are far apart in meaning is a candidate for a second look: it may hold
  two kinds of content.

- `item_pairs`: one row per pair of items, with `cosine`, `same_domain`,
  `same_theme`, `same_language` (when given) and `relation`. Every other
  table is computed from this one.

- `items_without_embedding`: the ids of the items that were left out.

## Details

The unit of the check is a pair of items from two different scales.
Pairs within one scale are left out, because the items of one scale
share their format and their author and are similar for that reason
alone.

How to read the result:

- An AUC is the probability that a randomly drawn pair of items that
  share a code is more similar than a randomly drawn pair that does not.
  0.5 means the coding says nothing about similarity, 1 that every coded
  pair is more similar than every other pair.

- The pairs are not independent, because every item is in many pairs, so
  no standard error is given. `leave_one_scale_out` shows instead
  whether the AUC hangs on one scale.

- Two scales can be close in wording for reasons that have nothing to do
  with content: the same language, response format or sentence frame.
  `auc_within_scale_pairs` removes such differences: a pair of items in
  the same domain is compared only with the other pairs of items of the
  same two scales.

The check says whether a coding follows the wording. It cannot say that
a coding is right: two items can be worded alike and ask about different
things, and the reverse.

## References

Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
taxonomic incommensurability in psychological measurement. *Nature Human
Behaviour, 9*(5), 944-954.
[doi:10.1038/s41562-024-02089-y](https://doi.org/10.1038/s41562-024-02089-y)

## See also

[`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
to make the embeddings.
[`plot_overlap_against_wording()`](https://cyplessen.github.io/scaleoverlap/reference/plot_overlap_against_wording.md)
to draw the Jaccard index of every pair of scales against the similarity
of their wording.
[`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md)
for a comparison of scales that needs the wording only and no coding.

## Examples

``` r
bank <- example_item_bank("depression")

# Made-up embeddings, so that the example runs without a language model:
# every item is the direction of its first domain plus noise. With real
# wording, embed_items() makes the embeddings.
set.seed(1)
items <- bank[!duplicated(bank$item_id), ]
domains <- unique(bank$domain)
domain_directions <- matrix(rnorm(length(domains) * 20), ncol = 20)
rownames(domain_directions) <- domains
embeddings <- domain_directions[items$domain, ] +
  matrix(rnorm(nrow(items) * 20), ncol = 20)
rownames(embeddings) <- items$item_id

check <- check_embedding(bank, embeddings)
check$overview
#> # A tibble: 1 × 9
#>   n_scales n_items n_item_pairs auc_domain auc_theme auc_domain_within_theme
#>      <int>   <int>        <int>      <dbl>     <dbl>                   <dbl>
#> 1        8     143         8791      0.835        NA                      NA
#> # ℹ 3 more variables: auc_within_scale_pairs <dbl>,
#> #   auc_without_one_scale_min <dbl>, auc_without_one_scale_max <dbl>
check$similarity
#> # A tibble: 2 × 4
#>   relation         n_pairs mean_cosine median_cosine
#>   <chr>              <int>       <dbl>         <dbl>
#> 1 Same domain          347     0.350         0.408  
#> 2 Different domain    8444    -0.00636      -0.00821
```
