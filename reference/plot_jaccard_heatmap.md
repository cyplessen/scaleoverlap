# Heat map of the pairwise Jaccard index

The lower triangle of the Jaccard matrix. Every cell is one pair of
scales, its value is printed in the cell and its colour runs from light
(little shared content) to dark (much shared content).

## Usage

``` r
plot_jaccard_heatmap(
  bank,
  direct_only = FALSE,
  title = NULL,
  subtitle = NULL,
  caption = NULL,
  text_size = 3.4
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

## Examples

``` r
bank <- example_item_bank("depression")
plot_jaccard_heatmap(bank)
```
