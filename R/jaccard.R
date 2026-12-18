# The Jaccard index is the overlap statistic of this package.
#
# For two scales A and B:
#
#   Jaccard = (domains covered by both) / (domains covered by at least one)
#
# 0 means the two scales share no content, 1 means they cover exactly the same
# domains. The index ignores how many items a scale spends on a domain: a
# domain is either covered or not.
#
# Fork: Fried (2017) counts direct and indirect coverage alike. The stricter
# alternative, counting only direct coverage, is available through
# `direct_only = TRUE`. It gives lower values, because compound items no longer
# create overlap.
#
# Other metrics (Dice, overlap coefficient, item-weighted Jaccard,
# chance-corrected z) are in overlap_metrics.R. The two functions here are
# the short names of the default and give exactly what they gave before.

#' Pairwise Jaccard index between scales, one row per pair
#'
#' The long form of the overlap: every pair of scales appears once, together
#' with the numbers the index is made of. If the bank has a `construct`
#' column, the result also says whether the two scales target the same
#' construct. That is the comparison of interest when scales with different
#' labels are suspected to measure overlapping content, or scales with the
#' same label different content.
#'
#' The same table with another overlap metric: [overlap_pairs()].
#'
#' @param bank An item bank with at least two scales, see [as_item_bank()].
#' @param direct_only If `TRUE`, only direct coverage counts. See
#'   [coverage_matrix()].
#'
#' @return A tibble with the columns `scale_a`, `scale_b`, `n_shared`,
#'   `n_union`, `jaccard`, `construct_a`, `construct_b` and `same_construct`
#'   (`NA` when the bank has no constructs).
#'
#' @examples
#' bank <- example_item_bank("depression")
#' jaccard_pairs(bank)
#'
#' # Do scales of the same construct overlap more than scales of different ones?
#' wellbeing <- example_item_bank("wellbeing")
#' pairs <- jaccard_pairs(wellbeing)
#' tapply(pairs$jaccard, pairs$same_construct, mean)
#' @export
jaccard_pairs <- function(bank, direct_only = FALSE) {
  # The computation lives in overlap_pairs(), which offers other metrics too.
  # This function stays as the short name of the default.
  overlap_pairs(bank, metric = "jaccard", direct_only = direct_only)
}


#' Pairwise Jaccard index between scales, as a matrix
#'
#' The same matrix with another overlap metric: [overlap_matrix()].
#'
#' @inheritParams jaccard_pairs
#'
#' @return A symmetric numeric matrix with one row and one column per scale.
#'   The diagonal is 1: a scale shares all of its content with itself.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' round(jaccard_matrix(bank), 2)
#' @export
jaccard_matrix <- function(bank, direct_only = FALSE) {
  overlap_matrix(bank, metric = "jaccard", direct_only = direct_only)
}
