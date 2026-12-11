# Dot plot of how much each scale overlaps with the others

One row per scale. The small points are the Jaccard indices with each of
the other scales, the large point is their mean. Scales are sorted by
the mean, so the scale that shares most content with the rest is at the
top.

## Usage

``` r
plot_scale_overlap(
  bank,
  direct_only = FALSE,
  title = NULL,
  subtitle = NULL,
  caption = NULL,
  text_size = 3.2
)
```

## Arguments

- bank:

  An item bank with at least two scales, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- direct_only:

  If `TRUE`, only direct coverage counts. See
  [`coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_matrix.md).

- title, subtitle, caption:

  Text of the figure. `NULL` writes a default from the data, `""` leaves
  the element out.

- text_size:

  Size of the numbers in the cells, in millimetres as in
  [`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html).

## Value

A ggplot object.

## Details

If the bank has a `construct` column with more than one construct, pairs
of scales that target the same construct are drawn in a second colour.
Scales of the same construct should overlap more than scales of
different constructs; this figure shows whether they do.

## Examples

``` r
bank <- example_item_bank("depression")
plot_scale_overlap(bank)


wellbeing <- example_item_bank("wellbeing")
plot_scale_overlap(wellbeing)
```
