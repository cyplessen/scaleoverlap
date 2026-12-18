# Gallery

Every figure of scaleoverlap, drawn from the example item banks of the
package. The code above each figure draws it; copy it and put in your
own bank. Three banks are used:

- `depression`: eight depression scales, seven of them with the coding
  of Fried (2017). All scales measure one construct.
- `wellbeing`: eight scales of life satisfaction, happiness, wellbeing,
  meaning, psychological richness and openness. The scales carry
  different labels (the column `construct`).
- `depression_llm`: a pool of 25 items written by a language model,
  coded to the domains of the depression bank, to set beside the
  established scales.

What each bank holds and how it was coded:
[`vignette("example-banks")`](https://cyplessen.github.io/scaleoverlap/articles/example-banks.md).

``` r

library(scaleoverlap)

depression <- example_item_bank("depression")
wellbeing <- example_item_bank("wellbeing")
depression_with_pool <- rbind(depression, example_item_bank("depression_llm"))
```

## Which scale covers which content

### Radial plot

Each ring is a scale, each spoke a content domain. A filled point is an
item about that domain alone, a hollow point a domain that is one part
of a broader item. Domains run clockwise from the most to the least
widely covered.

``` r

plot_coverage_radial(depression)
```

![Radial coverage plot of eight depression
scales.](gallery_files/figure-html/radial-depression-1.png)

When the scales measure different constructs, colour by construct. Rings
of one construct share a colour.

``` r

plot_coverage_radial(wellbeing, colour_by = "construct")
```

![Radial coverage plot of eight wellbeing scales, coloured by
construct.](gallery_files/figure-html/radial-wellbeing-1.png)

A new pool of items against the established scales: the ninth ring shows
which domains the pool covers that no scale covers, and which it leaves
out.

``` r

plot_coverage_radial(depression_with_pool)
```

![Radial coverage plot of eight depression scales and a pool of items
written by a language
model.](gallery_files/figure-html/radial-pool-1.png)

A figure about a few scales: highlight them and draw the others in grey.

``` r

two_scales <- highlight_scales(depression, scales = c("PHQ-9", "BDI"))
plot_coverage_radial(depression, colours = two_scales)
```

![Radial coverage plot of eight depression scales with the PHQ-9 and the
BDI in colour and the others in
grey.](gallery_files/figure-html/radial-highlight-1.png)

With many rings, a name is hard to follow to its ring.
`colour_scale_names` writes each name in the colour of its ring.

``` r

plot_coverage_radial(depression_with_pool, colour_scale_names = TRUE)
```

![Radial coverage plot of nine scales with the name of each scale in the
colour of its
ring.](gallery_files/figure-html/radial-coloured-names-1.png)

### Coverage matrix

The same information as a grid, easier to read exactly.
[`suggest_matrix_height()`](https://cyplessen.github.io/scaleoverlap/reference/suggest_matrix_height.md)
gives a height at which the domain names do not overlap.

``` r

suggest_matrix_height(depression)
#> [1] 12.6
plot_coverage_matrix(depression)
```

![Coverage matrix of eight depression scales: domains in rows, scales in
columns.](gallery_files/figure-html/matrix-depression-1.png)

``` r

plot_coverage_matrix(wellbeing, colour_by = "construct")
```

![Coverage matrix of eight wellbeing scales, coloured by
construct.](gallery_files/figure-html/matrix-wellbeing-1.png)

## How much two scales share

The overlap of two scales is the Jaccard index: the number of domains
both cover, divided by the number of domains at least one of them
covers. 0 means nothing in common, 1 the same domains.

### Heat map of every pair

``` r

plot_jaccard_heatmap(depression)
```

![Heat map of the Jaccard index of every pair of eight depression
scales.](gallery_files/figure-html/heatmap-depression-1.png)

``` r

plot_jaccard_heatmap(wellbeing)
```

![Heat map of the Jaccard index of every pair of eight wellbeing
scales.](gallery_files/figure-html/heatmap-wellbeing-1.png)

### Each scale against all the others

One row per scale, one point per other scale. In a bank with a
`construct` column, pairs of the same construct are marked, so you can
see whether scales of one construct share more content than scales of
different constructs.

``` r

plot_scale_overlap(depression)
```

![Overlap of each depression scale with each of the other
seven.](gallery_files/figure-html/scale-overlap-depression-1.png)

``` r

plot_scale_overlap(wellbeing)
```

![Overlap of each wellbeing scale with each of the others, pairs of the
same construct
marked.](gallery_files/figure-html/scale-overlap-wellbeing-1.png)

## Does the coding follow the wording?

The two figures of this section and the next need embeddings: one vector
per item, made by a language model from the wording
([`vignette("language-model")`](https://cyplessen.github.io/scaleoverlap/articles/language-model.md)).
The vectors here were made once with the model `all-mpnet-base-v2` and
are stored with the source of the package
([`dev/make_example_embeddings.R`](https://github.com/cyplessen/scaleoverlap/blob/main/dev/make_example_embeddings.R)).

One caveat for every figure below. The depression and wellbeing banks
hold short content labels, not the wording of the instruments, and the
person who coded the items wrote those labels. Their embeddings
therefore agree with the coding more than real wording would. The
figures show what the check looks like; they are no test of the example
coding. Only the 25 items of the pool are full sentences.

``` r

example_embeddings <- readRDS(
  file.path("..", "..", "dev", "example_embeddings", "all-mpnet-base-v2.rds")
)
item_embeddings <- example_embeddings$items
label_embeddings <- example_embeddings$labels
example_embeddings$model
#> [1] "sentence-transformers/all-mpnet-base-v2"
```

### Coded overlap against wording similarity

One point per pair of scales: how much content the coding says the two
share (Jaccard index), against how similar their wording is. The shaded
corners hold the pairs on which the two disagree; they are named beside
the panel. This figure works for every bank, and it is the one to use
when all scales carry the same label, as the depression scales do.

``` r

depression_check <- check_embedding(depression, item_embeddings)
depression_check$overview$auc_domain
#> [1] 0.9209
plot_overlap_against_wording(depression_check$scale_pairs)
```

![Coded overlap against wording similarity for the 28 pairs of eight
depression
scales.](gallery_files/figure-html/overlap-wording-depression-1.png)

With the pool of items written by a language model as a ninth scale:

``` r

pool_check <- check_embedding(depression_with_pool, item_embeddings)
plot_overlap_against_wording(pool_check$scale_pairs)
```

![Coded overlap against wording similarity for the 36 pairs of eight
depression scales and the item
pool.](gallery_files/figure-html/overlap-wording-pool-1.png)

It works for scales with different labels too, as a check of the coding:

``` r

wellbeing_check <- check_embedding(wellbeing, item_embeddings)
plot_overlap_against_wording(wellbeing_check$scale_pairs)
```

![Coded overlap against wording similarity for the 28 pairs of eight
wellbeing
scales.](gallery_files/figure-html/overlap-wording-wellbeing-1.png)

## Do the names match the content?

After Figure 4 of Wulff and Mata (2025). Each line is a pair of scales:
on the left how similar their labels are, on the right how similar their
items are. A pair with similar labels and dissimilar content is a
candidate for a jingle (one name for different things); a pair with
dissimilar labels and similar content a candidate for a jangle
(different names for one thing). This needs no coding, but it needs
scales whose labels differ.

### Eight wellbeing scales, six labels

``` r

wellbeing_pairs <- label_content_pairs(wellbeing, item_embeddings, label_embeddings)
plot_label_against_content(wellbeing_pairs)
```

![Label similarity against content similarity for the 28 pairs of eight
wellbeing scales, jingle and jangle candidates
named.](gallery_files/figure-html/label-content-wellbeing-1.png)

### Depression and wellbeing scales together

Sixteen scales, seven labels. All depression scales carry the label
“Depression”.

``` r

depression_labelled <- depression
depression_labelled$construct <- "Depression"
both_banks <- dplyr::bind_rows(depression_labelled, wellbeing)

both_pairs <- label_content_pairs(both_banks, item_embeddings, label_embeddings)
plot_label_against_content(both_pairs)
```

![Label similarity against content similarity for the 120 pairs of eight
depression and eight wellbeing
scales.](gallery_files/figure-html/label-content-both-1.png)

Several jingle candidates pair a depression scale with the Subjective
Happiness Scale. The model finds the labels “Depression” and “Happiness”
similar:

``` r

cosine <- function(a, b) sum(a * b) / sqrt(sum(a^2) * sum(b^2))
cosine(label_embeddings["Depression", ], label_embeddings["Happiness", ])
#> [1] 0.6324057
cosine(label_embeddings["Happiness", ], label_embeddings["Meaning", ])
#> [1] 0.2059842
```

Models of this kind learn from how words are used, and words for
opposites are used in similar places. So a label similarity says how
alike two names are in use, not that they name the same thing. Read the
left axis with that in mind.

### Why not the depression scales alone

In the depression bank every scale carries the label “Depression”, so
every pair of scales has a label similarity of exactly 1:

``` r

depression_pairs <- label_content_pairs(
  depression_labelled, item_embeddings, label_embeddings
)
table(depression_pairs$label_similarity)
#> 
#>  1 
#> 28
```

All 28 lines would start at one point. There is no difference in the
names to set against the difference in content, so no pair can be a
jingle or a jangle, and
[`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md)
stops with a message. For a family of scales with one label, use coded
overlap against wording similarity above. The article [Check the coding
against the
wording](https://cyplessen.github.io/scaleoverlap/articles/embedding-check.md)
explains the choice in detail.

## References

Fried, E. I. (2017). The 52 symptoms of major depression: Lack of
content overlap among seven common depression scales. *Journal of
Affective Disorders, 208*, 191-197.
<https://doi.org/10.1016/j.jad.2016.10.019>

Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
taxonomic incommensurability in psychological measurement. *Nature Human
Behaviour, 9*(5), 944-954. <https://doi.org/10.1038/s41562-024-02089-y>
