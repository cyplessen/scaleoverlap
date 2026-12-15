# scaleoverlap

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25098522.svg)](https://doi.org/10.5281/zenodo.25098522)

Scales that claim to measure the same construct often ask about
different things. `scaleoverlap` takes an item bank in which every item
is coded to one or more content domains, computes which scale covers
which domain and how strongly the scales overlap, and draws the result.

It works for any construct. Depression scales are the worked example,
following the content analysis of Fried (2017). A second example
compares scales of wellbeing, happiness, meaning, psychological richness
and openness (`example_item_bank("wellbeing")`).

## Install

scaleoverlap is published on
[R-universe](https://cyplessen.r-universe.dev/scaleoverlap). The second
repository in the call is CRAN, which holds the packages scaleoverlap
depends on.

``` r

install.packages(
  "scaleoverlap",
  repos = c("https://cyplessen.r-universe.dev", "https://cloud.r-project.org")
)
```

R-universe always holds the latest version. To install one fixed
release, for example to reproduce a paper, install its tag from GitHub:

``` r

# install.packages("pak")
pak::pak("cyplessen/scaleoverlap@v0.1.0")
```

## The idea in five lines

``` r

library(scaleoverlap)

depression <- example_item_bank("depression")

summarise_overlap(depression)     # headline numbers
plot_coverage_radial(depression)  # the figure
run_overlap_app()                 # the same, point and click
```

## Your own scales

An item bank is a table with one row per item and three required
columns: the item, the scale it belongs to and the content domain it
measures.

``` r

my_coding <- read.csv("my_coding.csv")

bank <- as_item_bank(
  my_coding,
  item_id = "id",
  scale = "questionnaire",
  domain = "symptom"
)
```

Three optional columns add detail:

- `direct`: does the item measure the domain in its own right (`TRUE`),
  or is the domain only one part of a broader item (`FALSE`)? Filled
  points versus hollow points in the figures.
- `construct`: what the scale is meant to measure. Needed when the bank
  mixes scales of different constructs.
- `item_text`: the wording, for your own reference.

An item that touches several domains is written with a separator,
`"Early insomnia; Hypersomnia"`, or on several rows. If there is no
`direct` column, items with one domain count as direct and items with
several domains as indirect.
[`item_bank_template()`](https://cyplessen.github.io/scaleoverlap/reference/item_bank_template.md)
returns a small table that shows all of this.

## Figures

### Which scale covers which content

[`plot_coverage_radial()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_radial.md)
draws each scale as a ring and each content domain as a spoke. Domains
run clockwise from the most to the least widely covered.

![Radial coverage plot of eight depression
scales](reference/figures/depression_radial.png)

Radial coverage plot of eight depression scales

[`plot_coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_matrix.md)
shows the same information as a grid, which is easier to read exactly.

![Coverage matrix of eight depression
scales](reference/figures/depression_matrix.png)

Coverage matrix of eight depression scales

The palette has twenty colours, so up to twenty scales get a colour
each. The first eight are the most distinct; the more scales a figure
has, the closer some of its colours are, and the labels of the rings and
columns say which scale is which. With more than twenty scales all
points are drawn in one colour. When a figure makes a point about a few
scales, highlight them and draw the others in grey:

``` r

depression <- example_item_bank("depression")  # eight scales

two_scales <- highlight_scales(depression, scales = c("PHQ-9", "BDI"))
plot_coverage_radial(depression, colours = two_scales)
```

In a radial plot with many rings, a name is hard to follow to its ring.
`colour_scale_names = TRUE` writes the name of each scale in the colour
of its ring. The default keeps the names black, which is easier to read:

``` r

plot_coverage_radial(depression, colour_scale_names = TRUE)
```

### How much two scales share

The overlap of two scales is the Jaccard index: the number of domains
both cover, divided by the number of domains at least one of them
covers.

[`plot_jaccard_heatmap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_jaccard_heatmap.md)
shows every pair,
[`plot_scale_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_scale_overlap.md)
shows how each scale relates to all the others.

![Jaccard heat map of eight depression
scales](reference/figures/depression_heatmap.png)

Jaccard heat map of eight depression scales

![Overlap of each depression scale with the
others](reference/figures/depression_scale_overlap.png)

Overlap of each depression scale with the others

## Scales of different constructs

When a bank has a `construct` column, the coverage plots can be coloured
by construct, and
[`plot_scale_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_scale_overlap.md)
marks pairs of scales that target the same construct. Scales of the same
construct should share more content than scales of different constructs.
Whether they do is an empirical question.

``` r

wellbeing <- example_item_bank("wellbeing")

plot_coverage_radial(wellbeing, colour_by = "construct")
plot_scale_overlap(wellbeing)

# Mean overlap within and between constructs
pairs <- jaccard_pairs(wellbeing)
tapply(pairs$jaccard, pairs$same_construct, mean)
```

![Radial coverage plot of eight wellbeing
scales](reference/figures/wellbeing_radial.png)

Radial coverage plot of eight wellbeing scales

![Overlap of each wellbeing scale with the
others](reference/figures/wellbeing_scale_overlap.png)

Overlap of each wellbeing scale with the others

## Functions

| Step | Functions |
|----|----|
| Read | [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md), [`read_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/read_item_bank.md), [`example_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/example_item_bank.md), [`item_bank_template()`](https://cyplessen.github.io/scaleoverlap/reference/item_bank_template.md) |
| Quantify | [`coverage_table()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_table.md), [`coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_matrix.md), [`jaccard_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_pairs.md), [`jaccard_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_matrix.md) |
| Summarise | [`summarise_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_overlap.md), [`summarise_scales()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_scales.md), [`summarise_domains()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_domains.md) |
| Draw | [`plot_coverage_radial()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_radial.md), [`plot_coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_matrix.md), [`plot_jaccard_heatmap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_jaccard_heatmap.md), [`plot_scale_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_scale_overlap.md), [`highlight_scales()`](https://cyplessen.github.io/scaleoverlap/reference/highlight_scales.md) |
| App | [`run_overlap_app()`](https://cyplessen.github.io/scaleoverlap/reference/run_overlap_app.md) |

## About the example data

Seven of the depression scales carry the coding published by Fried
(2017). All other example codings are illustrative and were written for
this package. They are not a published content analysis. Read the
vignette
[`vignette("example-banks")`](https://cyplessen.github.io/scaleoverlap/articles/example-banks.md)
before using them for anything but trying out the package.

## Citation

If you use scaleoverlap, please cite it:

> Plessen, C. Y. (2026). *scaleoverlap: Visualise and quantify content
> overlap between measurement scales* (Version 0.1.0) \[R package\].
> <https://doi.org/10.5281/zenodo.25098522>

`citation("scaleoverlap")` gives the same in R. The DOI above always
points to the latest version; each version also has its own DOI on
Zenodo (0.1.0:
[10.5281/zenodo.25098523](https://doi.org/10.5281/zenodo.25098523)).

## Reference

Fried, E. I. (2017). The 52 symptoms of major depression: Lack of
content overlap among seven common depression scales. *Journal of
Affective Disorders, 208*, 191-197.
