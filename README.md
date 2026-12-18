# scaleoverlap <a href="https://cyplessen.github.io/scaleoverlap/"><img src="man/figures/logo.png" align="right" height="140" alt="scaleoverlap website" /></a>

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25098522.svg)](https://doi.org/10.5281/zenodo.25098522)

Scales that claim to measure the same construct often ask about different
things. `scaleoverlap` takes an item bank in which every item is coded to one or
more content domains, computes which scale covers which domain and how strongly
the scales overlap, and draws the result. A language model, run on your own
computer, then checks the coding against the wording of the items and the
names of the scales against their content.

It works for any construct. Depression scales are the worked example, following
the content analysis of Fried (2017). A second example compares scales of
wellbeing, happiness, meaning, psychological richness and openness.

## What it does

![The workflow of scaleoverlap: an item bank leads to overlap statistics and their figures in plain R, and, optionally, through a language model that embeds the wording, to a check of the coding against the wording and a comparison of labels with content.](man/figures/workflow.png)

| You want to know | Functions | Needs |
|------------------|-----------|-------|
| [Which scale covers which content](#which-scale-covers-which-content) | `plot_coverage_radial()`, `plot_coverage_matrix()`, `coverage_table()` | the coding |
| [How much two scales share](#how-much-two-scales-share) | `jaccard_pairs()`, `plot_jaccard_heatmap()`, `plot_scale_overlap()`, `summarise_overlap()` | the coding |
| [Whether scales of one construct share more than scales of different constructs](#scales-of-different-constructs) | `plot_scale_overlap()`, `jaccard_pairs()` | the coding and a `construct` per scale |
| [How much the overlap depends on your choices](https://cyplessen.github.io/scaleoverlap/articles/multiverse.html) (granularity, metric, summary), and how well coders agree | `overlap_pairs()`, `multiverse_overlap()`, `summarise_multiverse()`, `plot_multiverse_summary()`, `plot_specification_curve()`, `compare_codings()` | the coding; one bank per granularity, and one per coder for their agreement |
| [Whether the coding follows the wording](#check-the-coding-against-the-wording) | `embed_items()`, `check_embedding()`, `plot_overlap_against_wording()` | the coding and the wording |
| [Whether the names of scales match their content (jingle and jangle)](#do-the-names-match-the-content) | `embed_labels()`, `label_content_pairs()`, `plot_label_against_content()` | the wording and scales with different labels |
| All of the overlap without writing code | `run_overlap_app()` | the coding |

The [gallery](https://cyplessen.github.io/scaleoverlap/articles/gallery.html)
shows every figure drawn from the example banks, several of each, with the
code that draws it.

## Install

scaleoverlap is published on
[R-universe](https://cyplessen.r-universe.dev/scaleoverlap). The second
repository in the call is CRAN, which holds the packages scaleoverlap depends
on.

```r
install.packages(
  "scaleoverlap",
  repos = c("https://cyplessen.r-universe.dev", "https://cloud.r-project.org")
)
```

R-universe always holds the latest version. To install one fixed release, for
example to reproduce a paper, install its tag from GitHub:

```r
# install.packages("pak")
pak::pak("cyplessen/scaleoverlap@v0.2.0")
```

The check against the wording also needs the R package reticulate
(`install.packages("reticulate")`); see [The language model in
R](#the-language-model-in-r) below.

## The idea in five lines

```r
library(scaleoverlap)

depression <- example_item_bank("depression")

summarise_overlap(depression)     # headline numbers
plot_coverage_radial(depression)  # the figure
run_overlap_app()                 # the same, point and click
```

## Your own scales

An item bank is a table with one row per item and three required columns: the
item, the scale it belongs to and the content domain it measures.

```r
my_coding <- read.csv("my_coding.csv")

bank <- as_item_bank(
  my_coding,
  item_id = "id",
  scale = "questionnaire",
  domain = "symptom"
)
```

Three optional columns add detail:

* `direct`: does the item measure the domain in its own right (`TRUE`), or is
  the domain only one part of a broader item (`FALSE`)? Filled points versus
  hollow points in the figures.
* `construct`: what the scale is meant to measure. Needed when the bank mixes
  scales of different constructs, and for the comparison of labels with
  content.
* `item_text`: the wording of the item. Needed for the check against the
  wording.

An item that touches several domains is written with a separator,
`"Early insomnia; Hypersomnia"`, or on several rows. If there is no `direct`
column, items with one domain count as direct and items with several domains as
indirect. `item_bank_template()` returns a small table that shows all of this.

## Which scale covers which content

`plot_coverage_radial()` draws each scale as a ring and each content domain as a
spoke. Domains run clockwise from the most to the least widely covered.

![Radial coverage plot of eight depression scales](man/figures/depression_radial.png)

`plot_coverage_matrix()` shows the same information as a grid, which is easier
to read exactly.

![Coverage matrix of eight depression scales](man/figures/depression_matrix.png)

The palette has twenty colours, so up to twenty scales get a colour each. The
first eight are the most distinct; the more scales a figure has, the closer
some of its colours are, and the labels of the rings and columns say which
scale is which. With more than twenty scales all points are drawn in one
colour. When a figure makes a point about a few scales, highlight them and
draw the others in grey:

```r
two_scales <- highlight_scales(depression, scales = c("PHQ-9", "BDI"))
plot_coverage_radial(depression, colours = two_scales)
```

In a radial plot with many rings, a name is hard to follow to its ring.
`colour_scale_names = TRUE` writes the name of each scale in the colour of its
ring. The default keeps the names black, which is easier to read.

## How much two scales share

The overlap of two scales is the Jaccard index: the number of domains both
cover, divided by the number of domains at least one of them covers.
`jaccard_pairs()` gives it for every pair, `summarise_overlap()` the mean and
the range, `summarise_scales()` one row per scale.

`plot_jaccard_heatmap()` shows every pair, `plot_scale_overlap()` shows how each
scale relates to all the others.

![Jaccard heat map of eight depression scales](man/figures/depression_heatmap.png)

![Overlap of each depression scale with the others](man/figures/depression_scale_overlap.png)

## Scales of different constructs

When a bank has a `construct` column, the coverage plots can be coloured by
construct, and `plot_scale_overlap()` marks pairs of scales that target the same
construct. Scales of the same construct should share more content than scales of
different constructs. Whether they do is an empirical question.

```r
wellbeing <- example_item_bank("wellbeing")

plot_coverage_radial(wellbeing, colour_by = "construct")
plot_scale_overlap(wellbeing)

# Mean overlap within and between constructs
pairs <- jaccard_pairs(wellbeing)
tapply(pairs$jaccard, pairs$same_construct, mean)
```

![Radial coverage plot of eight wellbeing scales](man/figures/wellbeing_radial.png)

![Overlap of each wellbeing scale with the others](man/figures/wellbeing_scale_overlap.png)

## Check the coding against the wording

Every number above rests on a coding: someone decided which domain each item
measures. That is a judgement. A sentence-embedding model reads the same items
without knowing the coding and gives every item a vector; items with similar
wording get similar vectors. If the coding follows what the items say, two
items coded to the same domain should be closer in wording than two items
coded to different domains. `check_embedding()` tests this for all pairs of
items from different scales.

```r
# A bank whose item_text holds the wording of the items
bank <- read_item_bank("my_items.csv")

embeddings <- embed_items(bank)             # runs a language model on your computer
check <- check_embedding(bank, embeddings)

check$overview     # AUC: 0.5 means the wording says nothing about the coding, 1 is full agreement
check$similarity   # mean similarity of pairs of items in the same and in different domains
check$domains      # how close in wording the items of each domain are
check$scale_pairs  # similarity of wording of every pair of scales, next to their Jaccard index

# Coded overlap against wording similarity, one point per pair of scales;
# the pairs on which the two disagree are named
plot_overlap_against_wording(check$scale_pairs)
```

![Coded overlap against wording similarity for the 28 pairs of eight depression scales, with the pairs on which coding and wording disagree named beside the panel](man/figures/depression_overlap_wording.png)

The figure above is drawn from the depression example bank with the model
`all-mpnet-base-v2`. The example banks hold short content labels, not the
wording of the instruments, so it shows what the check looks like and is no
test of their coding. The article [Check the coding against the
wording](https://cyplessen.github.io/scaleoverlap/articles/embedding-check.html)
(`vignette("embedding-check")`) works through every step and every column of
the result.

## Do the names match the content?

The same embeddings show whether scales with similar names ask similar things.
`label_content_pairs()` compares, for every pair of scales, how similar their
labels are (the `construct` column) and how similar their items are.
`plot_label_against_content()` draws both after Figure 4 of Wulff and Mata
(2025): a pair with similar labels and dissimilar content is a candidate for a
jingle (one name for different things), a pair with dissimilar labels and
similar content a candidate for a jangle (different names for one thing). This
needs no coding at all.

```r
label_embeddings <- embed_labels(bank)
pairs <- label_content_pairs(bank, embeddings, label_embeddings)

flag_jingle_jangle(pairs)
plot_label_against_content(pairs)
```

![Label similarity against content similarity for the 28 pairs of eight wellbeing scales, with jingle and jangle candidates named](man/figures/wellbeing_label_content.png)

### Which of the two figures?

The two figures answer different questions, and the bank decides which one
fits.

* **The scales carry different labels** (happiness, meaning, life
  satisfaction; or grit, conscientiousness and self-control): both
  figures work. Labels against content asks whether the names fit the items;
  coded overlap against wording asks whether the coding fits the items.
* **All scales carry the same label** (eight scales that all measure
  "depression"): every pair of scales then has the same label similarity,
  exactly 1. There is no difference in the names to set against the
  difference in content, so no pair can be a jingle or a jangle, and
  `plot_label_against_content()` stops with a message. Use
  `plot_overlap_against_wording()`: it sets the content against the coding
  instead of the names, and every pair of scales has a Jaccard index of its
  own.

The article on the check explains this in detail, and the gallery shows both
figures for several banks, including what goes wrong with labels that name
opposites.

## The language model in R

The model is a sentence-embedding model from the Python library
[sentence-transformers](https://www.sbert.net): a small relative of the large
language models (LLMs) behind chat assistants. It does not write text or
follow instructions; it only reads each item and returns a list of numbers
(768 for the default model). You stay in R:

* `embed_items()` and `embed_labels()` are the only functions that use Python.
  They call it through the R package reticulate, which installs Python, the
  library and the model by itself on the first call (a few minutes; later
  calls take seconds).
* The model runs on your computer. The wording of the items is not sent to any
  company or server, which matters for instruments under copyright. There is
  no account, no API key and nothing to pay.
* The default model, `all-mpnet-base-v2`, reads English; any other
  sentence-transformers model can be named, for example a multilingual one.
* `check_embedding()` and `label_content_pairs()` are plain R and take vectors
  made with any tool: a matrix with one row per item and the item ids as row
  names.

The article [Run the language model from
R](https://cyplessen.github.io/scaleoverlap/articles/language-model.html)
(`vignette("language-model")`) covers setup, what the first call downloads,
how to choose a model, how to use a Python you already have, and what to do
when it does not work.

## Functions

| Step | Functions |
|------|-----------|
| Read | `as_item_bank()`, `read_item_bank()`, `example_item_bank()`, `item_bank_template()` |
| Quantify | `coverage_table()`, `coverage_matrix()`, `jaccard_pairs()`, `jaccard_matrix()` |
| Summarise | `summarise_overlap()`, `summarise_scales()`, `summarise_domains()` |
| Draw | `plot_coverage_radial()`, `plot_coverage_matrix()`, `plot_jaccard_heatmap()`, `plot_scale_overlap()`, `highlight_scales()`, `suggest_matrix_height()` |
| Embed (Python, optional) | `embed_items()`, `embed_labels()` |
| Check the coding | `check_embedding()`, `flag_coding_wording_disagreement()`, `plot_overlap_against_wording()`, `find_tertile_cuts()` |
| Labels against content | `label_content_pairs()`, `flag_jingle_jangle()`, `plot_label_against_content()` |
| App | `run_overlap_app()` |

The [reference](https://cyplessen.github.io/scaleoverlap/reference/) documents
each function with a runnable example.

## About the example data

Seven of the depression scales carry the coding published by Fried (2017).
All other example codings are illustrative and were written for this package.
They are not a published content analysis. Read the vignette
`vignette("example-banks")` before using them for anything but trying out the
package.

## Citation

If you use scaleoverlap, please cite it:

> Plessen, C. Y. (2026). *scaleoverlap: Visualise and quantify content overlap
> between measurement scales* (Version 0.2.0) [R package].
> https://doi.org/10.5281/zenodo.25098522

`citation("scaleoverlap")` gives the same in R. The DOI above always points to
the latest version; each version also has its own DOI on Zenodo
(0.2.0: [10.5281/zenodo.25384315](https://doi.org/10.5281/zenodo.25384315);
0.1.0: [10.5281/zenodo.25098523](https://doi.org/10.5281/zenodo.25098523)).

## References

Fried, E. I. (2017). The 52 symptoms of major depression: Lack of content
overlap among seven common depression scales. *Journal of Affective Disorders,
208*, 191-197.

Reimers, N., & Gurevych, I. (2019). Sentence-BERT: Sentence embeddings using
Siamese BERT-networks. *Proceedings of EMNLP-IJCNLP 2019*, 3980-3990.
https://doi.org/10.18653/v1/D19-1410

Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
taxonomic incommensurability in psychological measurement. *Nature Human
Behaviour, 9*(5), 944-954. https://doi.org/10.1038/s41562-024-02089-y
