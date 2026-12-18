# Summary tables: one per level of the analysis (scale, domain, whole bank).

#' Summarise each scale
#'
#' @param bank An item bank with at least two scales, see [as_item_bank()].
#' @param direct_only If `TRUE`, only direct coverage counts. See
#'   [coverage_matrix()].
#' @param metric The overlap metric, `"jaccard"` by default. See
#'   [overlap_pairs()] for the five metrics.
#'
#' @return A tibble with one row per scale and the columns `scale`,
#'   `construct`, `n_items`, `n_domains` (domains the scale covers),
#'   `n_unique_domains` (domains no other scale in the bank covers) and
#'   `mean_jaccard` (mean Jaccard index with all other scales). With another
#'   metric the last column is named after it, for example `mean_dice`.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' summarise_scales(bank)
#' summarise_scales(bank, metric = "weighted_jaccard")
#' @export
summarise_scales <- function(bank,
                             direct_only = FALSE,
                             metric = c("jaccard", "dice", "overlap_coefficient",
                                        "weighted_jaccard", "chance_z")) {
  metric <- match.arg(metric)
  bank <- prepare_bank(bank, min_scales = 2)
  covered <- coverage_matrix(bank, direct_only = direct_only)
  overlap <- overlap_matrix(bank, metric = metric, direct_only = direct_only)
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

  scale_summary <- dplyr::tibble(
    scale = factor(scales, levels = scales),
    construct = bank$construct[match(scales, as.character(bank$scale))],
    n_items = as.integer(n_items_per_scale[scales]),
    n_domains = as.integer(colSums(covered)),
    n_unique_domains = as.integer(colSums(covered[is_unique_domain, , drop = FALSE])),
    mean_overlap = as.numeric(rowMeans(overlap, na.rm = TRUE))
  )
  # The column is named after the metric (mean_jaccard, mean_dice, ...), so
  # that a mean of one metric is never read as a mean of another.
  names(scale_summary)[names(scale_summary) == "mean_overlap"] <- paste0("mean_", metric)
  scale_summary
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
#'   `n_domains_all_scales` (domains covered by every scale). With another
#'   metric the three overlap columns are named after it, for example
#'   `mean_dice`, `min_dice` and `max_dice`.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' summarise_overlap(bank)
#' summarise_overlap(bank, metric = "chance_z")
#' @export
summarise_overlap <- function(bank,
                              direct_only = FALSE,
                              metric = c("jaccard", "dice", "overlap_coefficient",
                                         "weighted_jaccard", "chance_z")) {
  metric <- match.arg(metric)
  bank <- prepare_bank(bank, min_scales = 2)
  covered <- coverage_matrix(bank, direct_only = direct_only)
  pairs <- overlap_pairs(bank, metric = metric, direct_only = direct_only)
  pair_values <- pairs[[metric]]

  n_scales <- ncol(covered)
  n_scales_per_domain <- rowSums(covered)

  # Items are counted within scales: two scales may both call an item "item_1".
  n_items <- nrow(unique(bank[, c("scale", "item_id")]))

  overview <- dplyr::tibble(
    n_scales = n_scales,
    n_items = n_items,
    n_domains = nrow(covered),
    mean_overlap = mean(pair_values, na.rm = TRUE),
    min_overlap = min(pair_values, na.rm = TRUE),
    max_overlap = max(pair_values, na.rm = TRUE),
    n_domains_one_scale = sum(n_scales_per_domain == 1),
    n_domains_all_scales = sum(n_scales_per_domain == n_scales)
  )
  # Named after the metric, as in summarise_scales().
  overlap_columns <- c("mean_overlap", "min_overlap", "max_overlap")
  names(overview)[match(overlap_columns, names(overview))] <-
    c(paste0("mean_", metric), paste0("min_", metric), paste0("max_", metric))
  overview
}
