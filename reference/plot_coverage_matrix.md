# Dot matrix of which scale covers which content domain

One row per content domain, one column per scale. A filled point means
the scale has an item of its own for the domain, a hollow point means
the domain is only part of a broader item. The last column counts the
scales that cover the domain.

## Usage

``` r
plot_coverage_matrix(
  bank,
  colour_by = c("scale", "construct"),
  domain_order = c("frequency", "data", "alphabetical"),
  colours = NULL,
  title = NULL,
  subtitle = NULL,
  caption = NULL,
  text_size = 3
)
```

## Arguments

- bank:

  An item bank, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- colour_by:

  Colour the points by `"scale"` or by `"construct"`.

- domain_order:

  Order of the domains around the circle: `"frequency"` (most widely
  covered first), `"data"` (order of first appearance in the bank) or
  `"alphabetical"`.

- colours:

  Optional named character vector of colours, one per scale (or per
  construct). By default a fixed palette of twenty colours is used, of
  which the first eight are the most distinct. With more than twenty
  scales (or constructs) all points are drawn in one colour.
  [`highlight_scales()`](https://cyplessen.github.io/scaleoverlap/reference/highlight_scales.md)
  builds a vector that colours a few scales and draws the others in
  grey.

- title, subtitle, caption:

  Text of the figure. `NULL` writes a default from the data, `""` leaves
  the element out.

- text_size:

  Size of the domain and scale labels, in millimetres as in
  [`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html).

## Value

A ggplot object. The figure needs about 0.2 inches of height per domain
plus 2 inches for titles;
[`suggest_matrix_height()`](https://cyplessen.github.io/scaleoverlap/reference/suggest_matrix_height.md)
does the sum.

## Examples

``` r
bank <- example_item_bank("depression")
plot_coverage_matrix(bank)
```
