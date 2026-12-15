# Get started with scaleoverlap

Scales that claim to measure the same construct often ask about
different things. `scaleoverlap` takes an item bank in which every item
is coded to one or more content domains, computes which scale covers
which domain and how strongly the scales overlap, and draws the result.

``` r

library(scaleoverlap)
```

## An item bank

An item bank is a table with one row per link between an item and a
content domain. The package ships example banks; the depression bank
holds the eight scales of the worked example, seven of them with the
coding of Fried (2017). What each example bank holds is described in
[`vignette("example-banks")`](https://cyplessen.github.io/scaleoverlap/articles/example-banks.md).

``` r

depression <- example_item_bank("depression")
head(depression)
#> # A tibble: 6 × 6
#>   item_id scale construct domain          direct item_text                      
#>   <chr>   <fct> <chr>     <chr>           <lgl>  <chr>                          
#> 1 phq9_1  PHQ-9 NA        Interest loss   FALSE  Reduced interest or pleasure   
#> 2 phq9_1  PHQ-9 NA        Pleasure loss   FALSE  Reduced interest or pleasure   
#> 3 phq9_2  PHQ-9 NA        Sad mood        FALSE  Low mood or hopelessness       
#> 4 phq9_2  PHQ-9 NA        Pessimism       FALSE  Low mood or hopelessness       
#> 5 phq9_3  PHQ-9 NA        Early insomnia  FALSE  Sleep problems (too little or …
#> 6 phq9_3  PHQ-9 NA        Middle insomnia FALSE  Sleep problems (too little or …
```

## The numbers

[`summarise_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_overlap.md)
gives the headline numbers,
[`summarise_scales()`](https://cyplessen.github.io/scaleoverlap/reference/summarise_scales.md)
one row per scale and
[`jaccard_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_pairs.md)
one row per pair of scales.

``` r

summarise_overlap(depression)
#> # A tibble: 1 × 8
#>   n_scales n_items n_domains mean_jaccard min_jaccard max_jaccard
#>      <int>   <int>     <int>        <dbl>       <dbl>       <dbl>
#> 1        8     143        52        0.434       0.256       0.727
#> # ℹ 2 more variables: n_domains_one_scale <int>, n_domains_all_scales <int>
summarise_scales(depression)
#> # A tibble: 8 × 6
#>   scale construct n_items n_domains n_unique_domains mean_jaccard
#>   <fct> <chr>       <int>     <int>            <int>        <dbl>
#> 1 PHQ-9 NA              9        18                0        0.493
#> 2 BDI   NA             21        25                3        0.491
#> 3 HRSD  NA             17        22                2        0.421
#> 4 CES-D NA             20        21                7        0.315
#> 5 IDS   NA             30        33                5        0.466
#> 6 QIDS  NA             16        20                0        0.507
#> 7 MADRS NA             10        12                2        0.358
#> 8 SDS   NA             20        23                2        0.421
```

## The figures

[`plot_coverage_radial()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_radial.md)
draws each scale as a ring and each content domain as a spoke. Domains
run clockwise from the most to the least widely covered.

``` r

plot_coverage_radial(depression)
```

![](scaleoverlap_files/figure-html/radial-1.png)

With many scales, `colour_scale_names = TRUE` writes the name of each
scale in the colour of its ring.

[`plot_coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_matrix.md)
shows the same as a grid, which is easier to read exactly.

``` r

plot_coverage_matrix(depression)
```

![](scaleoverlap_files/figure-html/matrix-1.png)

The overlap of two scales is the Jaccard index: the number of domains
both cover, divided by the number of domains at least one of them
covers.
[`plot_jaccard_heatmap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_jaccard_heatmap.md)
shows every pair,
[`plot_scale_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_scale_overlap.md)
how each scale relates to all the others.

``` r

plot_jaccard_heatmap(depression)
```

![](scaleoverlap_files/figure-html/heatmap-1.png)

``` r

plot_scale_overlap(depression)
```

![](scaleoverlap_files/figure-html/scale-overlap-1.png)

## Your own scales

Three columns are required: the item, the scale it belongs to and the
content domain it measures.
[`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md)
takes a data frame and the names of these columns;
[`read_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/read_item_bank.md)
reads a CSV file in the format of
[`item_bank_template()`](https://cyplessen.github.io/scaleoverlap/reference/item_bank_template.md).

``` r

item_bank_template()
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
```

``` r

my_coding <- read.csv("my_coding.csv")

bank <- as_item_bank(
  my_coding,
  item_id = "id",
  scale = "questionnaire",
  domain = "symptom"
)
```

## The app

[`run_overlap_app()`](https://cyplessen.github.io/scaleoverlap/reference/run_overlap_app.md)
opens a Shiny app that gives access to the same functions without
writing code: load an example or upload a file, choose the scales, and
download every figure and table.

``` r

run_overlap_app()
```
