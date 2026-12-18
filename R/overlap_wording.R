# Coded overlap against the similarity of the wording, for pairs of scales.
#
# check_embedding() gives two measures of how much content two scales share:
# the Jaccard index of the coded domains, which rests on the coding, and the
# similarity of the wording, which rests on a language model. Most pairs of
# scales are high on both or low on both. The functions in this file and in
# plot_overlap_against_wording.R find and draw the pairs on which the two
# measures disagree.
#
# This is the comparison for an item bank in which (nearly) all scales carry
# the same label, such as scales that all measure depression. There the
# figure of label similarity against content similarity (label_content.R,
# after Wulff and Mata, 2025) has nothing to show on its label axis.
#
# The functions were written for the figure of one paper and are kept in
# step with it.

#' Mark the pairs of scales on which coding and wording disagree
#'
#' Two kinds of pair are of interest. A pair that was coded alike (high
#' overlap) and is worded differently (low wording similarity) may share
#' domains that the two scales ask about in different words, or the coding
#' may have put items together that do not belong together. A pair that was
#' coded apart (low overlap) and is worded alike may share a format or a
#' language, or the coding may have split what belongs together. Neither is
#' an error by itself. Both are places to read the items of the two scales
#' side by side.
#'
#' Without cut points a pair counts as high on a measure in the top third of
#' the pairs and as low in the bottom third. The cut points are a convention
#' and not a test. If the two measures had nothing to do with each other, a
#' ninth of the pairs would fall into each of the two corners by chance, so a
#' count means little without that number next to it.
#'
#' Fork: a pair counts as high or low by cut points, and a pair exactly on a
#' cut point counts as beyond it, as in [flag_jingle_jangle()]. The
#' alternative is the distance of a pair from a line fitted through all
#' pairs, which needs a model of how the two measures relate.
#'
#' @param pairs A data frame with one row per pair of scales that holds both
#'   measures: the table `scale_pairs` of [check_embedding()].
#' @param overlap_cuts,wording_cuts Named vectors with `lower` and `upper`. A
#'   pair is high at or above `upper` and low at or below `lower`. `lower`
#'   has to be smaller than `upper`, so that no pair can be both. `NULL` uses
#'   thirds of the pairs, see [find_tertile_cuts()].
#' @param overlap_column Name of the column with the coded overlap.
#' @param wording_column Name of the column with the similarity of the
#'   wording. The default is the cosine of the mean item vectors of the two
#'   scales; `"mean_best_match"` and `"mean_cosine"` are the two other
#'   summaries of [check_embedding()].
#'
#' @return `pairs` with the factor `disagreement`: "Coded alike, worded
#'   differently", "Coded apart, worded alike" or "Neither".
#'
#' @seealso [plot_overlap_against_wording()] to draw the pairs.
#'
#' @examples
#' pairs <- data.frame(
#'   scale_a = c("A", "A", "B"),
#'   scale_b = c("B", "C", "C"),
#'   jaccard = c(0.6, 0.1, 0.6),
#'   cosine_of_means = c(0.3, 0.8, 0.8)
#' )
#' flag_coding_wording_disagreement(
#'   pairs,
#'   overlap_cuts = c(lower = 0.2, upper = 0.5),
#'   wording_cuts = c(lower = 0.4, upper = 0.7)
#' )
#' @export
flag_coding_wording_disagreement <- function(pairs,
                                             overlap_cuts = NULL,
                                             wording_cuts = NULL,
                                             overlap_column = "jaccard",
                                             wording_column = "cosine_of_means") {
  cuts <- find_overlap_wording_cuts(pairs, overlap_cuts, wording_cuts, overlap_column, wording_column)
  overlap <- pairs[[overlap_column]]
  wording <- pairs[[wording_column]]

  is_alike_differently <- overlap >= cuts$overlap[["upper"]] & wording <= cuts$wording[["lower"]]
  is_apart_alike <- overlap <= cuts$overlap[["lower"]] & wording >= cuts$wording[["upper"]]

  disagreement <- rep("Neither", nrow(pairs))
  disagreement[is_alike_differently] <- "Coded alike, worded differently"
  disagreement[is_apart_alike] <- "Coded apart, worded alike"
  pairs$disagreement <- factor(
    disagreement,
    levels = c("Coded alike, worded differently", "Coded apart, worded alike", "Neither")
  )
  pairs
}


# ---- internal helpers --------------------------------------------------------

#' Check the table of pairs and settle the cut points of both measures
#'
#' The flags and the figure need the same cut points, so both get them from
#' here: the shaded corners of the figure and the marked pairs then cannot
#' disagree.
#'
#' @param pairs,overlap_cuts,wording_cuts,overlap_column,wording_column As in
#'   [flag_coding_wording_disagreement()].
#' @return A list with the two named vectors `overlap` and `wording`, each
#'   with `lower` and `upper`. Cut points that were `NULL` are the thirds of
#'   the pairs.
#' @noRd
find_overlap_wording_cuts <- function(pairs, overlap_cuts, wording_cuts, overlap_column, wording_column) {
  if (!is.data.frame(pairs)) {
    stop("`pairs` must be a data frame with one row per pair of scales.", call. = FALSE)
  }
  missing_columns <- setdiff(c(overlap_column, wording_column), names(pairs))
  if (length(missing_columns) > 0) {
    stop(
      "Column(s) not found in `pairs`: ",
      paste0("`", missing_columns, "`", collapse = ", "), ".",
      call. = FALSE
    )
  }
  # A pair without one of the two measures can be neither high nor low. It is
  # not dropped silently, because the counts of the corners are read against
  # the number of all pairs.
  if (anyNA(pairs[[overlap_column]]) || anyNA(pairs[[wording_column]])) {
    stop(
      "Some pairs have no overlap or no wording similarity. ",
      "Leave them out before this step, and say so where the result is reported.",
      call. = FALSE
    )
  }

  if (is.null(overlap_cuts)) {
    overlap_cuts <- find_tertile_cuts(pairs[[overlap_column]])
  }
  if (is.null(wording_cuts)) {
    wording_cuts <- find_tertile_cuts(pairs[[wording_column]])
  }
  has_both_names <- function(cuts) {
    is.numeric(cuts) && all(c("lower", "upper") %in% names(cuts))
  }
  if (!has_both_names(overlap_cuts) || !has_both_names(wording_cuts)) {
    stop(
      "`overlap_cuts` and `wording_cuts` must be numeric vectors named `lower` and `upper`.",
      call. = FALSE
    )
  }
  if (overlap_cuts[["lower"]] >= overlap_cuts[["upper"]] ||
        wording_cuts[["lower"]] >= wording_cuts[["upper"]]) {
    stop(
      "The lower cut has to be smaller than the upper cut, for the overlap and ",
      "for the wording. Thirds of the pairs give no such cuts when many pairs ",
      "have the same value, for example a Jaccard index of 0; set the cuts by ",
      "hand then.",
      call. = FALSE
    )
  }
  list(overlap = overlap_cuts, wording = wording_cuts)
}
