# Height that suits a coverage matrix

The matrix has one row per domain, so its height should grow with the
number of domains. Use the result as the `height` when saving the
figure.

## Usage

``` r
suggest_matrix_height(bank, inches_per_domain = 0.2, inches_for_text = 2.2)
```

## Arguments

- bank:

  An item bank, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- inches_per_domain:

  Height of one row.

- inches_for_text:

  Height reserved for title, legend, column labels and caption.

## Value

A height in inches.

## Examples

``` r
bank <- example_item_bank("depression")
suggest_matrix_height(bank)
#> [1] 12.6
```
