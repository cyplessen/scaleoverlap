#' scaleoverlap: content overlap between measurement scales
#'
#' The package answers one question: when several scales claim to measure the
#' same thing, how much of their content do they actually share?
#'
#' The workflow has three steps.
#'
#' 1. Bring an item bank into the standard format with [as_item_bank()] or
#'    [read_item_bank()]. Every row links one item of one scale to one content
#'    domain.
#' 2. Quantify the overlap with [coverage_table()], [jaccard_matrix()],
#'    [jaccard_pairs()] and the `summarise_*()` functions.
#' 3. Draw it with [plot_coverage_radial()], [plot_coverage_matrix()],
#'    [plot_jaccard_heatmap()] and [plot_scale_overlap()], or open the app with
#'    [run_overlap_app()].
#'
#' The approach follows the content analysis of depression scales by
#' Fried (2017).
#'
#' @references
#' Fried, E. I. (2017). The 52 symptoms of major depression: Lack of content
#' overlap among seven common depression scales. *Journal of Affective
#' Disorders, 208*, 191-197. \doi{10.1016/j.jad.2016.10.019}
#'
#' @keywords internal
#' @importFrom rlang .data
"_PACKAGE"
