# Compare the labels of scales with the content of their items

For every pair of scales: how similar are the two labels, and how
similar is the wording of the items? A pair with similar labels and
dissimilar content is a candidate for a jingle (one name for different
things), a pair with dissimilar labels and similar content a candidate
for a jangle (different names for one thing). The approach follows Wulff
and Mata (2025). It uses the wording only and needs no coding of the
items.

## Usage

``` r
label_content_pairs(bank, embeddings, label_embeddings)
```

## Arguments

- bank:

  An item bank with at least two scales and a `construct` for every
  scale, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).
  Item ids must be unique across scales.

- embeddings:

  The embeddings of the items, see
  [`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md).
  Items without an embedding are left out, and so is a scale none of
  whose items has one.

- label_embeddings:

  The embeddings of the labels: a numeric matrix with one row per
  construct, named with the constructs. Make it with
  [`embed_labels()`](https://cyplessen.github.io/scaleoverlap/reference/embed_labels.md),
  with the same model as the embeddings of the items.

## Value

A tibble with one row per pair of scales: `scale_a`, `scale_b`,
`label_a`, `label_b`, `same_label`, `label_similarity` (1 for the same
label) and `content_similarity`.

## Details

The label of a scale is its `construct`. The content of a scale is the
mean of the embeddings of its items, each scaled to length 1 first, so
that every item counts the same. Both similarities are cosines.

The content similarity here is not the `mean_cosine` of
[`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md):
that one is the mean over all pairs of items of two scales, this one the
cosine of the two mean vectors. The mean vector is used because the
figure follows Wulff and Mata.
[`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md)
gives the same number as `cosine_of_means` in its table `scale_pairs`.

## References

Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
taxonomic incommensurability in psychological measurement. *Nature Human
Behaviour, 9*(5), 944-954.
[doi:10.1038/s41562-024-02089-y](https://doi.org/10.1038/s41562-024-02089-y)

## See also

[`flag_jingle_jangle()`](https://cyplessen.github.io/scaleoverlap/reference/flag_jingle_jangle.md)
to mark the candidates,
[`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md)
to draw them.

## Examples

``` r
# Made-up embeddings in two dimensions, so that the example runs without a
# language model. Scales A and B share a label, but B asks about what C
# asks about.
raw <- data.frame(
  item_id = c("a1", "a2", "b1", "b2", "c1", "c2"),
  scale = c("A", "A", "B", "B", "C", "C"),
  construct = c("Mood", "Mood", "Mood", "Mood", "Sleep", "Sleep"),
  domain = c("sad", "sad", "sleep", "sleep", "sleep", "sleep")
)
bank <- as_item_bank(raw)
embeddings <- rbind(
  a1 = c(1, 0), a2 = c(1, 0.2), b1 = c(0.1, 1), b2 = c(0, 1),
  c1 = c(0, 1), c2 = c(0.2, 1)
)
label_embeddings <- rbind(Mood = c(1, 0), Sleep = c(0, 1))

label_content_pairs(bank, embeddings, label_embeddings)
#> # A tibble: 3 × 7
#>   scale_a scale_b label_a label_b same_label label_similarity content_similarity
#>   <chr>   <chr>   <chr>   <chr>   <lgl>                 <dbl>              <dbl>
#> 1 A       B       Mood    Mood    TRUE                      1              0.148
#> 2 A       C       Mood    Sleep   FALSE                     0              0.196
#> 3 B       C       Mood    Sleep   FALSE                     0              0.999
```
