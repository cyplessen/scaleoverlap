# Radial plot of which scale covers which content domain

Each ring is a scale and each spoke is a content domain. A filled point
means the scale has an item of its own for the domain, a hollow point
means the domain is only part of a broader item. With the default
ordering the domains shared by most scales sit at the start of the
circle and the domains found in a single scale at the end, so the amount
of shared and idiosyncratic content can be read from the shape of the
figure.

## Usage

``` r
plot_coverage_radial(
  bank,
  colour_by = c("scale", "construct"),
  domain_order = c("frequency", "data", "alphabetical"),
  colours = NULL,
  title = NULL,
  subtitle = NULL,
  caption = NULL,
  text_size = 2.7,
  show_mean_overlap = TRUE,
  colour_scale_names = FALSE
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

- show_mean_overlap:

  If `TRUE`, the mean Jaccard index is printed in the centre of the
  figure.

- colour_scale_names:

  If `TRUE`, the name of each scale is written in the colour of the
  points on its ring (with `colour_by = "construct"`, in the colour of
  its construct). This helps in a figure with many rings, where a name
  is hard to follow to its ring by position alone. The default `FALSE`
  writes all names in black, which is easier to read: some colours of
  the palette are light on white.

## Value

A ggplot object. It is drawn for a square format; save it with equal
width and height, for example
`ggplot2::ggsave("radial.png", width = 9, height = 9.5)`.

## Examples

``` r
bank <- example_item_bank("depression")
plot_coverage_radial(bank)


wellbeing <- example_item_bank("wellbeing")
plot_coverage_radial(wellbeing, colour_by = "construct")


# Scale names in the colour of their ring
plot_coverage_radial(bank, colour_scale_names = TRUE)
```
