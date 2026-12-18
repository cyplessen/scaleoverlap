# Check the coding against the wording

Every number of scaleoverlap rests on a coding: someone decided which
content domain each item measures. That is a judgement. This article
shows how to hold the coding against a measure that is not a judgement:
how similar the wording of the items is, as a sentence-embedding model
reads it. The approach follows Wulff and Mata (2025).

A sentence-embedding model turns the wording of an item into a vector of
numbers, its embedding. Items that say similar things get vectors that
point in a similar direction, and the cosine of the angle between two
vectors measures how similar they are. The model knows neither the
scales nor the coding. If the coding follows what the items say, two
items coded to the same domain should be closer in wording than two
items coded to different domains.

``` r

library(scaleoverlap)
```

## The workflow

![Diagram of the workflow. The item bank feeds two branches: the coding
by people, and embed_items(), which turns the wording into vectors. Both
lead into check_embedding(), which returns tables and the data of
plot_overlap_against_wording(). A third path leads from the vectors
through embed_labels() and label_content_pairs() to
plot_label_against_content().](embedding-check_files/figure-html/workflow-1.png)

The item bank holds the wording of every item in `item_text` and the
coding in `domain`. People code the items;
[`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
turns the wording into vectors.
[`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md)
brings the two together. Only
[`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
and
[`embed_labels()`](https://cyplessen.github.io/scaleoverlap/reference/embed_labels.md)
use Python. Everything else is plain R and takes a matrix of vectors
made with any tool.

## 1. An item bank with wording

The check needs the wording of the items, not a short label of what an
item asks: a label written by the person who coded the item already
carries their reading of it. Put the wording in the column `item_text`
of the bank (see
[`item_bank_template()`](https://cyplessen.github.io/scaleoverlap/reference/item_bank_template.md)).
Item ids must be unique across scales, because they link every item to
its vector.

``` r

bank <- read_item_bank("my_items.csv")
```

The example banks of this package hold short content labels and no
wording. So this article uses the depression bank with made-up vectors
whose truth is known. That shows what the results look like and how to
read them. It is no test of the coding of the example bank.

## 2. The embeddings

[`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
runs a sentence-embedding model on the wording and returns one vector
per item, with the item ids as row names.

``` r

embeddings <- embed_items(bank)
saveRDS(embeddings, "item_embeddings.rds")
```

- The model runs on your computer. The wording is not sent anywhere,
  which matters for instruments under copyright.
- [`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
  needs the R package reticulate (version 1.41 or later). On the first
  call reticulate sets up Python, the Python library
  sentence-transformers and the model, several hundred megabytes in all.
  Later calls use the stored copies.
- The default model, `all-mpnet-base-v2`, reads English. For wording in
  more than one language, a multilingual model places the languages in
  one space:
  `embed_items(bank, model = "sentence-transformers/paraphrase-multilingual-mpnet-base-v2")`.
- The same model gives the same vectors every time. Compute them once
  and keep them with [`saveRDS()`](https://rdrr.io/r/base/readRDS.html).
- Vectors made with another tool work as well: a numeric matrix with one
  row per item and the item ids as row names.

What the model is, how R runs it through Python, what the first call
downloads and how to set it up:
[`vignette("language-model")`](https://cyplessen.github.io/scaleoverlap/articles/language-model.md).

For this article the vectors are made up. Every item gets three parts: a
direction that all items share (real items of one construct are all
somewhat alike in wording), the direction of each domain it is coded to,
and noise. So items of the same domain are closer by construction, and
the check should find that.

``` r

bank <- example_item_bank("depression")

set.seed(12)
n_dimensions <- 50
domains <- unique(bank$domain)
item_ids <- unique(bank$item_id)

shared_direction <- rnorm(n_dimensions)
domain_directions <- matrix(rnorm(length(domains) * n_dimensions), nrow = length(domains))
rownames(domain_directions) <- domains

noise <- matrix(rnorm(length(item_ids) * n_dimensions, sd = 1.5), nrow = length(item_ids))
embeddings <- sweep(noise, 2, shared_direction, "+")
rownames(embeddings) <- item_ids

# The bank has one row per link between an item and a domain, so an item
# coded to two domains gets both directions.
for (row in seq_len(nrow(bank))) {
  item <- bank$item_id[row]
  domain <- bank$domain[row]
  embeddings[item, ] <- embeddings[item, ] + domain_directions[domain, ]
}
```

## 3. The check

[`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md)
takes the bank and the vectors. The unit of the check is a pair of items
from two different scales. Pairs within one scale are left out, because
the items of one scale share their format and their author and are alike
for that reason alone.

``` r

check <- check_embedding(bank, embeddings)
dplyr::glimpse(check$overview)
#> Rows: 1
#> Columns: 9
#> $ n_scales                  <int> 8
#> $ n_items                   <int> 143
#> $ n_item_pairs              <int> 8791
#> $ auc_domain                <dbl> 0.9125488
#> $ auc_theme                 <dbl> NA
#> $ auc_domain_within_theme   <dbl> NA
#> $ auc_within_scale_pairs    <dbl> 0.9044726
#> $ auc_without_one_scale_min <dbl> 0.9031251
#> $ auc_without_one_scale_max <dbl> 0.9221518
```

`auc_domain` is the probability that a randomly drawn pair of items in
the same domain is more similar in wording than a randomly drawn pair in
different domains. 0.5 means that the coding says nothing about the
wording, 1 that every pair in the same domain is more similar than every
other pair. Every item is in many pairs, so the pairs are not
independent and no standard error is given. Instead the AUC is computed
again without each scale in turn; the range (`auc_without_one_scale_min`
to `auc_without_one_scale_max`) shows whether the result hangs on one
scale. `auc_within_scale_pairs` compares pairs only with other pairs of
the same two scales, which removes differences between scales in
language or response format.

`similarity` gives the mean cosine of the pairs at each level of the
coding.

``` r

check$similarity
#> # A tibble: 2 × 4
#>   relation         n_pairs mean_cosine median_cosine
#>   <chr>              <int>       <dbl>         <dbl>
#> 1 Same domain          347       0.415         0.418
#> 2 Different domain    8444       0.170         0.172
```

When the vectors are given to the wrong items, the coding says nothing
about the wording, and the AUC falls to about 0.5:

``` r

shuffled_embeddings <- embeddings
rownames(shuffled_embeddings) <- sample(rownames(embeddings))
check_embedding(bank, shuffled_embeddings)$overview$auc_domain
#> [1] 0.5111803
```

`domains` lists every domain with the mean cosine of the pairs of items
inside it, least similar first. A domain whose items are far apart in
wording is worth a second look: it may hold two kinds of content.

``` r

head(check$domains)
#> # A tibble: 6 × 4
#>   domain          n_items n_pairs mean_cosine
#>   <chr>             <int>   <int>       <dbl>
#> 1 Pleasure loss         7      21       0.335
#> 2 Concentration         7      21       0.350
#> 3 Retardation           4       6       0.358
#> 4 Indecisiveness        4       6       0.361
#> 5 Middle insomnia       8      28       0.383
#> 6 Early insomnia        8      28       0.394
```

Two arguments widen the check:

- `theme_bank`: the same items coded to broader themes, as a second item
  bank. The check then also says whether the themes follow the wording
  (`auc_theme`), and whether the domains carry meaning beyond the themes
  (`auc_domain_within_theme`).
- `language` and `same_language_only`: when the bank holds wording in
  more than one language, similarities across languages are lower
  throughout. `same_language_only = TRUE` keeps only pairs of items in
  the same language.

``` r

check_embedding(
  bank,
  embeddings,
  theme_bank = my_theme_bank,
  language = item_language,      # a vector named with the item ids
  same_language_only = TRUE
)
```

## 4. Pairs of scales

`scale_pairs` has one row per pair of scales: their Jaccard index (how
many domains they share, from the coding) next to three summaries of how
close they are in wording. `cosine_of_means` treats each scale as a
whole, as Wulff and Mata do: the vectors of its items are averaged, and
the two mean vectors are compared. `mean_best_match` finds, for every
item, the most similar item of the other scale. `mean_cosine` is the
mean over all pairs of their items.

``` r

head(check$scale_pairs[, c("scale_a", "scale_b", "jaccard", "cosine_of_means", "mean_best_match", "mean_cosine")])
#> # A tibble: 6 × 6
#>   scale_a scale_b jaccard cosine_of_means mean_best_match mean_cosine
#>   <chr>   <chr>     <dbl>           <dbl>           <dbl>       <dbl>
#> 1 PHQ-9   BDI       0.654           0.752           0.422       0.155
#> 2 PHQ-9   HRSD      0.429           0.702           0.383       0.140
#> 3 PHQ-9   CES-D     0.345           0.777           0.396       0.169
#> 4 PHQ-9   IDS       0.5             0.778           0.409       0.165
#> 5 PHQ-9   QIDS      0.727           0.807           0.453       0.179
#> 6 PHQ-9   MADRS     0.429           0.720           0.446       0.171
check$scale_level
#> # A tibble: 1 × 5
#>   coding n_scale_pairs cor_best_match cor_mean_cosine cor_cosine_of_means
#>   <chr>          <int>          <dbl>           <dbl>               <dbl>
#> 1 domain            28          0.541         -0.0800               0.306
```

`scale_level` gives the rank correlation of the Jaccard index with each
of the three summaries. With eight scales it rests on 28 pairs, so it
moves a good deal from one set of vectors to the next.

[`plot_overlap_against_wording()`](https://cyplessen.github.io/scaleoverlap/reference/plot_overlap_against_wording.md)
draws the two against each other, one point per pair of scales. The
shaded corners hold the pairs on which the coding and the wording
disagree: pairs in the top third of overlap and the bottom third of
wording, and the reverse. If the two had nothing to do with each other,
about a ninth of the pairs would fall into each corner by chance.

``` r

plot_overlap_against_wording(check$scale_pairs)
```

![Scatter plot of coded overlap (Jaccard index) against wording
similarity for the 28 pairs of the eight example scales, with made-up
vectors. The pairs in the two shaded corners are named in lists beside
the panel.](embedding-check_files/figure-html/overlap-wording-1.png)

[`flag_coding_wording_disagreement()`](https://cyplessen.github.io/scaleoverlap/reference/flag_coding_wording_disagreement.md)
returns the same marks as a table. A pair coded alike but worded
differently may point to a coding that is too generous; a pair coded
apart but worded alike may point to scales that ask similar things in
different words, or to a shared format. Both are candidates for a second
look, not errors.

``` r

flags <- flag_coding_wording_disagreement(check$scale_pairs)
flags[flags$disagreement != "Neither", c("scale_a", "scale_b", "jaccard", "cosine_of_means", "disagreement")]
#> # A tibble: 4 × 5
#>   scale_a scale_b jaccard cosine_of_means disagreement                   
#>   <chr>   <chr>     <dbl>           <dbl> <fct>                          
#> 1 PHQ-9   BDI       0.654           0.752 Coded alike, worded differently
#> 2 PHQ-9   IDS       0.5             0.778 Coded alike, worded differently
#> 3 CES-D   IDS       0.256           0.837 Coded apart, worded alike      
#> 4 CES-D   SDS       0.333           0.829 Coded apart, worded alike
```

## 5. Labels against content

A second question needs no coding at all: do scales with similar names
ask similar things? Wulff and Mata (2025) compare, for every pair of
scales, how similar their labels are with how similar their items are. A
pair with similar labels and dissimilar content is a candidate for a
jingle; a pair with dissimilar labels and similar content a candidate
for a jangle.

[`embed_labels()`](https://cyplessen.github.io/scaleoverlap/reference/embed_labels.md)
embeds the label of each scale (the column `construct` of the bank),
[`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md)
computes both similarities, and
[`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md)
draws them.

``` r

label_embeddings <- embed_labels(bank)
pairs <- label_content_pairs(bank, embeddings, label_embeddings)

flag_jingle_jangle(pairs)
plot_label_against_content(pairs)
```

This figure needs scales with different labels. The next section says
why, and which figure to use instead.

## 6. Which figure for which bank

The check draws two figures. Both have one point or line per pair of
scales, and both mark the pairs on which two measures disagree. But they
answer different questions and need different banks.

|  | [`plot_overlap_against_wording()`](https://cyplessen.github.io/scaleoverlap/reference/plot_overlap_against_wording.md) | [`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md) |
|----|----|----|
| Question | Does the coding agree with the wording? | Do the names of the scales match what their items ask? |
| Compares | the Jaccard index of the coding with the similarity of the wording | the similarity of the labels with the similarity of the wording |
| Needs | the coding and the wording | the labels (`construct`) and the wording; no coding |
| Works for | every bank with two or more scales | banks whose scales carry different labels |
| Marks | pairs coded alike but worded differently, and pairs coded apart but worded alike | jingle candidates (similar labels, dissimilar content) and jangle candidates (dissimilar labels, similar content) |

### Labels against content needs labels that differ

A jingle is one name for different things, a jangle different names for
one thing. To find either, the figure compares how similar the names of
two scales are with how similar their items are. That only works when
the names differ: a bank of happiness, life satisfaction, meaning and
wellbeing scales, or of grit, conscientiousness and self-control scales,
each with a construct of its own.

In the depression bank every scale measures depression, so every scale
carries the label “Depression”. Then every pair of scales has a label
similarity of exactly 1:

``` r

depression_labelled <- bank
depression_labelled$construct <- "Depression"
one_label <- rbind(Depression = rnorm(n_dimensions))

same_label_pairs <- label_content_pairs(depression_labelled, embeddings, one_label)
table(same_label_pairs$label_similarity)
#> 
#>  1 
#> 28
```

The left axis of the figure would hold all 28 pairs in one point. There
is no difference in the names to set against the difference in content,
so the figure could only sort the pairs by content, and no pair can be a
jingle or a jangle.
[`flag_jingle_jangle()`](https://cyplessen.github.io/scaleoverlap/reference/flag_jingle_jangle.md)
and
[`plot_label_against_content()`](https://cyplessen.github.io/scaleoverlap/reference/plot_label_against_content.md)
stop in that case, because thirds of identical values give no cut
points:

``` r

flag_jingle_jangle(same_label_pairs)
#> Error:
#> ! The lower cut has to be smaller than the upper cut, for the labels and for the content. Thirds of the pairs give no such cuts when many pairs have the same similarity; set the cuts by hand then.
```

The full names of the scales are no way out. “Beck Depression Inventory”
and “Patient Health Questionnaire” differ in the names of authors and in
words such as “Inventory”, not in what they claim to measure, so a
difference between them says nothing about jingle or jangle. A bank with
a few labels that differ only a little, such as “Depression” and
“Postnatal depression”, gives many ties: set `label_cuts` by hand there,
or use the figure below.

### Coding against wording works for every bank

[`plot_overlap_against_wording()`](https://cyplessen.github.io/scaleoverlap/reference/plot_overlap_against_wording.md)
uses the coding where the other figure uses the names. Every pair of
scales has its own Jaccard index, whatever the scales are called, so the
figure works for every bank. It is the figure to use for a family of
scales that all carry one label, such as the depression scales above. In
a bank whose scales carry different labels it can be drawn as well, next
to the figure of labels against content: then one figure checks the
coding and the other the names.

### Reading either figure

- Both mark the pairs in the top third of one measure and the bottom
  third of the other. If the two measures had nothing to do with each
  other, about a ninth of the pairs would fall into each marked group by
  chance.
- A marked pair is a candidate for a second look, not an error. Two
  scales can be close in wording because they share a format or a
  sentence frame, and far apart because one is written for clinicians
  and the other for patients.
- The similarity of two labels comes from the same model as the
  similarity of the items. Models of this kind learn from how words are
  used, and words for opposites are used in similar places: on one
  model, “Depression” and “Happiness” came out more similar than
  “Happiness” and “Meaning”. Read the similarity of two labels with that
  in mind.

The website of the package shows both figures drawn from the example
banks with a real model, in the
[gallery](https://cyplessen.github.io/scaleoverlap/articles/gallery.html).

## Reading the result

- The check says whether the coding follows the wording. It cannot say
  that the coding is right: two items can be worded alike and ask about
  different things, and the reverse.
- Scales can be close in wording for reasons other than content: the
  same language, the same response format, or a shared sentence frame
  such as “In my life …”. `auc_within_scale_pairs` and
  `same_language_only` take out the first two.
- A model reads wording as it was trained to read it. Report which model
  was used, and check that the result holds with a second one.

## In a paper

- Install a fixed version of scaleoverlap and name it, together with the
  model and the version of the Python library sentence-transformers.
- Compute the vectors once and keep them with
  [`saveRDS()`](https://rdrr.io/r/base/readRDS.html).
- The vectors are computed from the wording. Where the wording may not
  be shared, keep the vectors out of public repositories as well.

## References

Reimers, N., & Gurevych, I. (2019). Sentence-BERT: Sentence embeddings
using Siamese BERT-networks. *Proceedings of EMNLP-IJCNLP 2019*,
3980-3990. <https://doi.org/10.18653/v1/D19-1410>

Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
taxonomic incommensurability in psychological measurement. *Nature Human
Behaviour, 9*(5), 944-954. <https://doi.org/10.1038/s41562-024-02089-y>
