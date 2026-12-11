# A small template that shows the input format

Returns a few made-up rows that show every column
[`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md)
understands. Write it to a CSV file, replace the rows with your own
coding and read it back with
[`read_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/read_item_bank.md).

## Usage

``` r
item_bank_template()
```

## Value

A data frame with the columns `item_id`, `scale`, `construct`,
`item_text`, `domain` and `direct`.

## Examples

``` r
template <- item_bank_template()
template
#>   item_id   scale  construct                                   item_text
#> 1     a_1 Scale A Depression                                  I feel sad
#> 2     a_2 Scale A Depression Trouble falling asleep or sleeping too much
#> 3     a_3 Scale A Depression                                I feel tired
#> 4     b_1 Scale B Depression                      Low mood, hopelessness
#> 5     b_2 Scale B Depression                         Waking up too early
#>                        domain direct
#> 1                    Sad mood     NA
#> 2 Early insomnia; Hypersomnia     NA
#> 3                     Fatigue     NA
#> 4      Sad mood; Hopelessness     NA
#> 5               Late insomnia   TRUE
as_item_bank(template)
#> # A tibble: 7 × 6
#>   item_id scale   construct  domain         direct item_text                    
#>   <chr>   <fct>   <chr>      <chr>          <lgl>  <chr>                        
#> 1 a_1     Scale A Depression Sad mood       TRUE   I feel sad                   
#> 2 a_2     Scale A Depression Early insomnia FALSE  Trouble falling asleep or sl…
#> 3 a_2     Scale A Depression Hypersomnia    FALSE  Trouble falling asleep or sl…
#> 4 a_3     Scale A Depression Fatigue        TRUE   I feel tired                 
#> 5 b_1     Scale B Depression Sad mood       FALSE  Low mood, hopelessness       
#> 6 b_1     Scale B Depression Hopelessness   FALSE  Low mood, hopelessness       
#> 7 b_2     Scale B Depression Late insomnia  TRUE   Waking up too early          
```
