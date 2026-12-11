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

#' Jaccard index between two sets of domains
#'
#' @param covered_a,covered_b Logical vectors of the same length: does scale A
#'   (or B) cover each domain?
#' @return A list with `n_shared`, `n_union` and `jaccard`. The index is `NA`
#'   when neither scale covers any domain, because 0 / 0 has no meaning.
#' @noRd
jaccard_index <- function(covered_a, covered_b) {
  n_shared <- sum(covered_a & covered_b)
  n_union <- sum(covered_a | covered_b)
  jaccard <- if (n_union == 0) NA_real_ else n_shared / n_union
  list(n_shared = n_shared, n_union = n_union, jaccard = jaccard)
}


#' Pairwise Jaccard index between scales, one row per pair
#'
#' The long form of the overlap: every pair of scales appears once, together
#' with the numbers the index is made of. If the bank has a `construct`
#' column, the result also says whether the two scales target the same
#' construct. That is the comparison of interest when scales with different
#' labels are suspected to measure overlapping content, or scales with the
#' same label different content.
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
  bank <- prepare_bank(bank, min_scales = 2)
  covered <- coverage_matrix(bank, direct_only = direct_only)
  scales <- colnames(covered)

  # combn() lists every unordered pair once: (1,2), (1,3), ..., (k-1,k).
  pair_index <- utils::combn(length(scales), 2)
  n_pairs <- ncol(pair_index)

  n_shared <- integer(n_pairs)
  n_union <- integer(n_pairs)
  jaccard <- numeric(n_pairs)
  for (pair in seq_len(n_pairs)) {
    result <- jaccard_index(
      covered_a = covered[, pair_index[1, pair]],
      covered_b = covered[, pair_index[2, pair]]
    )
    n_shared[pair] <- result$n_shared
    n_union[pair] <- result$n_union
    jaccard[pair] <- result$jaccard
  }

  # Look up the construct of each scale. match() on the first row of each
  # scale is enough because as_item_bank() guarantees one construct per scale.
  construct_of_scale <- bank$construct[match(scales, as.character(bank$scale))]
  construct_a <- construct_of_scale[pair_index[1, ]]
  construct_b <- construct_of_scale[pair_index[2, ]]

  dplyr::tibble(
    scale_a = scales[pair_index[1, ]],
    scale_b = scales[pair_index[2, ]],
    n_shared = n_shared,
    n_union = n_union,
    jaccard = jaccard,
    construct_a = construct_a,
    construct_b = construct_b,
    same_construct = construct_a == construct_b
  )
}


#' Pairwise Jaccard index between scales, as a matrix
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
  bank <- prepare_bank(bank, min_scales = 2)
  pairs <- jaccard_pairs(bank, direct_only = direct_only)
  scales <- levels(bank$scale)

  overlap <- matrix(
    NA_real_,
    nrow = length(scales),
    ncol = length(scales),
    dimnames = list(scales, scales)
  )
  diag(overlap) <- 1

  # Fill both triangles from the long table, so that the matrix and the table
  # can never disagree.
  row_index <- match(pairs$scale_a, scales)
  column_index <- match(pairs$scale_b, scales)
  overlap[cbind(row_index, column_index)] <- pairs$jaccard
  overlap[cbind(column_index, row_index)] <- pairs$jaccard
  overlap
}
