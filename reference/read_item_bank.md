# Read an item bank from a CSV file

A thin wrapper: reads the file and passes it to
[`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

## Usage

``` r
read_item_bank(path, ...)
```

## Arguments

- path:

  Path to a CSV file.

- ...:

  Column names and other arguments passed on to
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

## Value

An item bank, see
[`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

## Examples

``` r
path <- system.file("extdata", "depression_items.csv", package = "scaleoverlap")
read_item_bank(path)
#> # A tibble: 177 × 6
#>    item_id scale construct domain            direct item_text                   
#>    <chr>   <fct> <chr>     <chr>             <lgl>  <chr>                       
#>  1 phq9_1  PHQ-9 NA        Interest loss     FALSE  Reduced interest or pleasure
#>  2 phq9_1  PHQ-9 NA        Pleasure loss     FALSE  Reduced interest or pleasure
#>  3 phq9_2  PHQ-9 NA        Sad mood          FALSE  Low mood or hopelessness    
#>  4 phq9_2  PHQ-9 NA        Pessimism         FALSE  Low mood or hopelessness    
#>  5 phq9_3  PHQ-9 NA        Early insomnia    FALSE  Sleep problems (too little …
#>  6 phq9_3  PHQ-9 NA        Middle insomnia   FALSE  Sleep problems (too little …
#>  7 phq9_3  PHQ-9 NA        Hypersomnia       FALSE  Sleep problems (too little …
#>  8 phq9_4  PHQ-9 NA        Fatigue           FALSE  Tiredness, low energy       
#>  9 phq9_4  PHQ-9 NA        Energy loss       FALSE  Tiredness, low energy       
#> 10 phq9_5  PHQ-9 NA        Appetite decrease FALSE  Appetite change (less or mo…
#> # ℹ 167 more rows
```
