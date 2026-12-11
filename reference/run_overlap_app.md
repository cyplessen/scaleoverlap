# Open the scale overlap app

Starts a Shiny app in which you can load one of the example item banks
or upload your own coding as a CSV file, choose the scales to compare,
look at the four figures and the summary tables, and download them.

## Usage

``` r
run_overlap_app(...)
```

## Arguments

- ...:

  Arguments passed on to
  [`shiny::shinyApp()`](https://rdrr.io/pkg/shiny/man/shinyApp.html),
  for example `options = list(launch.browser = TRUE)`.

## Value

A Shiny app object. Printing it starts the app.

## Examples

``` r
if (interactive()) {
  run_overlap_app()
}
```
