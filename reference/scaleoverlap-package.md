# scaleoverlap: content overlap between measurement scales

The package answers one question: when several scales claim to measure
the same thing, how much of their content do they actually share?

## Details

The workflow has three steps.

1.  Bring an item bank into the standard format with
    [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md)
    or
    [`read_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/read_item_bank.md).
    Every row links one item of one scale to one content domain.

2.  Quantify the overlap with
    [`coverage_table()`](https://cyplessen.github.io/scaleoverlap/reference/coverage_table.md),
    [`jaccard_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_matrix.md),
    [`jaccard_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/jaccard_pairs.md)
    and the `summarise_*()` functions.

3.  Draw it with
    [`plot_coverage_radial()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_radial.md),
    [`plot_coverage_matrix()`](https://cyplessen.github.io/scaleoverlap/reference/plot_coverage_matrix.md),
    [`plot_jaccard_heatmap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_jaccard_heatmap.md)
    and
    [`plot_scale_overlap()`](https://cyplessen.github.io/scaleoverlap/reference/plot_scale_overlap.md),
    or open the app with
    [`run_overlap_app()`](https://cyplessen.github.io/scaleoverlap/reference/run_overlap_app.md).

The approach follows the content analysis of depression scales by Fried
(2017).

## References

Fried, E. I. (2017). The 52 symptoms of major depression: Lack of
content overlap among seven common depression scales. *Journal of
Affective Disorders, 208*, 191-197.
[doi:10.1016/j.jad.2016.10.019](https://doi.org/10.1016/j.jad.2016.10.019)

## See also

Useful links:

- <https://github.com/cyplessen/scaleoverlap>

- <https://cyplessen.github.io/scaleoverlap/>

- Report bugs at <https://github.com/cyplessen/scaleoverlap/issues>

## Author

**Maintainer**: Constantin Yves Plessen
<34313394+cyplessen@users.noreply.github.com>
([ORCID](https://orcid.org/0000-0002-4907-3505)) \[copyright holder\]

Authors:

- Constantin Yves Plessen <34313394+cyplessen@users.noreply.github.com>
  ([ORCID](https://orcid.org/0000-0002-4907-3505)) \[copyright holder\]
