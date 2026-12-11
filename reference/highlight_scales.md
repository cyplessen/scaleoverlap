# Colour a few scales and draw the others in grey

Builds the `colours` argument of
[`plot_coverage_radial()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_radial.md)
and
[`plot_coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_matrix.md)
for a figure that is about some of the scales: the highlighted scales
each get a colour, all other scales are drawn in grey.

## Usage

``` r
highlight_scales(bank, scales)
```

## Arguments

- bank:

  An item bank, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- scales:

  Names of the scales to highlight. They receive the colours of the
  palette in the order in which the scales appear in the bank.

## Value

A named character vector with one colour per scale of the bank.

## Details

Use it when a figure compares many scales but makes a point about a few
of them. The fewer scales are highlighted, the easier their colours are
to tell apart: the palette has twenty colours, and its first eight are
the most distinct. At most twenty scales can be highlighted. With more
than twenty scales and no highlighting, all points are drawn in one
colour.

## Examples

``` r
bank <- example_item_bank("depression_update")
colours <- highlight_scales(bank, scales = c("PROMIS", "MDRS-22", "GMDS"))
plot_coverage_radial(bank, colours = colours)
```
