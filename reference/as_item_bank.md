# Bring an item bank into the standard format

Takes any data frame that lists items, the scale each item belongs to
and the content domain each item measures, and returns it in the format
every other function of the package expects.

## Usage

``` r
as_item_bank(
  data,
  item_id = "item_id",
  scale = "scale",
  domain = "domain",
  direct = NULL,
  item_text = NULL,
  construct = NULL,
  domain_sep = ";"
)
```

## Arguments

- data:

  A data frame with one row per item, or one row per item-domain link.

- item_id:

  Name of the column that identifies the item. Must be unique within a
  scale.

- scale:

  Name of the column with the scale (questionnaire) the item belongs to.

- domain:

  Name of the column with the content domain(s) of the item.

- direct:

  Name of the column that says whether the item measures the domain
  directly. Accepts `TRUE`/`FALSE`, `1`/`0`, `"yes"`/`"no"` and
  `"direct"`/`"indirect"`. Optional. If `NULL`, a column called `direct`
  is used when it exists.

- item_text:

  Name of the column with the item wording. Optional. If `NULL`, a
  column called `item_text` is used when it exists.

- construct:

  Name of the column with the construct a scale is meant to measure (for
  example "Meaning" or "Happiness"). Optional, and only needed when the
  scales in the bank target different constructs. If `NULL`, a column
  called `construct` is used when it exists.

- domain_sep:

  Separator between several domains in one cell.

## Value

A tibble with the columns `item_id`, `scale` (a factor whose levels keep
the order in which the scales first appear), `construct`, `domain`,
`direct` and `item_text`, one row per item-domain link.

## Details

An item may measure more than one domain. There are two ways to say so:
repeat the item on several rows, or write several domains into one cell,
separated by `domain_sep` (for example `"Early insomnia; Hypersomnia"`).
Both can be mixed in the same file.

The `direct` column separates two kinds of coverage, following Fried
(2017): a scale covers a domain *directly* when it has an item that is
specifically about that domain, and *indirectly* when the domain is only
one part of a broader item. If no `direct` column is given, or a cell is
empty, the rule is: an item with exactly one domain covers it directly,
an item with several domains covers each of them indirectly.

## Examples

``` r
raw <- data.frame(
  id = c("a1", "a2", "b1"),
  questionnaire = c("Scale A", "Scale A", "Scale B"),
  symptom = c("Sad mood", "Early insomnia; Hypersomnia", "Sad mood")
)
as_item_bank(raw, item_id = "id", scale = "questionnaire", domain = "symptom")
#> # A tibble: 4 × 6
#>   item_id scale   construct domain         direct item_text
#>   <chr>   <fct>   <chr>     <chr>          <lgl>  <chr>    
#> 1 a1      Scale A NA        Sad mood       TRUE   NA       
#> 2 a2      Scale A NA        Early insomnia FALSE  NA       
#> 3 a2      Scale A NA        Hypersomnia    FALSE  NA       
#> 4 b1      Scale B NA        Sad mood       TRUE   NA       
```
