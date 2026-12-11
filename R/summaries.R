# Summary tables: one per level of the analysis (scale, domain, whole bank).

#' Summarise each scale
#'
#' @param bank An item bank with at least two scales, see [as_item_bank()].
#' @param direct_only If `TRUE`, only direct coverage counts. See
#'   [coverage_matrix()].
#'
#' @return A tibble with one row per scale and the columns `scale`,
#'   `construct`, `n_items`, `n_domains` (domains the scale covers),
#'   `n_unique_domains` (domains no other scale in the bank covers) and
#'   `mean_jaccard` (mean Jaccard index with all other scales).
#'
#' @examples
#' bank <- example_item_bank("depression")
#' summarise_scales(bank)
#' @export
summarise_scales <- function(bank, direct_only = FALSE) {
  bank <- prepare_bank(bank, min_scales = 2)
  covered <- coverage_matrix(bank, direct_only = direct_only)
  overlap <- jaccard_matrix(bank, direct_only = direct_only)
  scales <- colnames(covered)

  # A domain is unique to a scale when exactly one scale covers it.
  n_scales_per_domain <- rowSums(covered)
  is_unique_domain <- n_scales_per_domain == 1

  # The diagonal (a scale with itself) is always 1 and must not enter the mean.
  diag(overlap) <- NA

  n_items_per_scale <- tapply(
    bank$item_id,
    bank$scale,
    function(item_ids) length(unique(item_ids))
  )

  dplyr::tibble(
    scale = factor(scales, levels = scales),
    construct = bank$construct[match(scales, as.character(bank$scale))],
    n_items = as.integer(n_items_per_scale[scales]),
    n_domains = as.integer(colSums(covered)),
    n_unique_domains = as.integer(colSums(covered[is_unique_domain, , drop = FALSE])),
    mean_jaccard = as.numeric(rowMeans(overlap, na.rm = TRUE))
  )
}


#' Summarise each domain
#'
#' @param bank An item bank, see [as_item_bank()].
#'
#' @return A tibble with one row per domain, sorted from the most to the least
#'   widely covered, with the columns `domain`, `n_scales` (scales that cover
#'   the domain), `n_direct` (scales that cover it directly), `n_items` and
#'   `scales` (the names of the covering scales, comma-separated).
#'
#' @examples
#' bank <- example_item_bank("depression")
#' summarise_domains(bank)
#' @export
summarise_domains <- function(bank) {
  bank <- prepare_bank(bank)
  coverage <- coverage_table(bank)

  domains <- dplyr::group_by(coverage, .data$domain)
  domains <- dplyr::summarise(
    domains,
    n_scales = dplyr::n(),
    n_direct = sum(.data$direct),
    n_items = sum(.data$n_items),
    scales = paste(.data$scale, collapse = ", "),
    .groups = "drop"
  )

  # Ties are broken by direct coverage and then alphabetically, so that the
  # order is the same on every run and every machine.
  dplyr::arrange(
    domains,
    dplyr::desc(.data$n_scales),
    dplyr::desc(.data$n_direct),
    .data$domain
  )
}


#' Summarise the overlap of the whole bank in one row
#'
#' The headline numbers of a content analysis.
#'
#' @inheritParams summarise_scales
#'
#' @return A one-row tibble with `n_scales`, `n_items`, `n_domains`,
#'   `mean_jaccard`, `min_jaccard`, `max_jaccard` (over all pairs of scales),
#'   `n_domains_one_scale` (domains covered by a single scale) and
#'   `n_domains_all_scales` (domains covered by every scale).
#'
#' @examples
#' bank <- example_item_bank("depression")
#' summarise_overlap(bank)
#' @export
summarise_overlap <- function(bank, direct_only = FALSE) {
  bank <- prepare_bank(bank, min_scales = 2)
  covered <- coverage_matrix(bank, direct_only = direct_only)
  pairs <- jaccard_pairs(bank, direct_only = direct_only)

  n_scales <- ncol(covered)
  n_scales_per_domain <- rowSums(covered)

  # Items are counted within scales: two scales may both call an item "item_1".
  n_items <- nrow(unique(bank[, c("scale", "item_id")]))

  dplyr::tibble(
    n_scales = n_scales,
    n_items = n_items,
    n_domains = nrow(covered),
    mean_jaccard = mean(pairs$jaccard, na.rm = TRUE),
    min_jaccard = min(pairs$jaccard, na.rm = TRUE),
    max_jaccard = max(pairs$jaccard, na.rm = TRUE),
    n_domains_one_scale = sum(n_scales_per_domain == 1),
    n_domains_all_scales = sum(n_scales_per_domain == n_scales)
  )
}
