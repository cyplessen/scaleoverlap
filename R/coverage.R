# Coverage: which scale covers which domain.
#
# Everything else in the package (Jaccard index, summaries, figures) is built
# on the two functions in this file.

#' Which scale covers which domain
#'
#' Collapses the item bank to one row per scale and domain. A scale covers a
#' domain directly as soon as one of its items measures the domain directly;
#' otherwise the coverage is indirect.
#'
#' @param bank An item bank, see [as_item_bank()].
#'
#' @return A tibble with one row per covered scale-domain combination and the
#'   columns `scale`, `construct`, `domain`, `n_items` (number of items of the
#'   scale that touch the domain), `direct` (logical) and `coverage` (a factor
#'   with the levels `"direct"` and `"indirect"`). Combinations a scale does
#'   not cover have no row.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' coverage_table(bank)
#' @export
coverage_table <- function(bank) {
  bank <- prepare_bank(bank)

  coverage <- dplyr::group_by(bank, .data$scale, .data$construct, .data$domain)
  coverage <- dplyr::summarise(
    coverage,
    n_items = dplyr::n_distinct(.data$item_id),
    # One specific item is enough: the domain is then measured in its own right.
    direct = any(.data$direct),
    .groups = "drop"
  )

  coverage$coverage <- factor(
    ifelse(coverage$direct, "direct", "indirect"),
    levels = c("direct", "indirect")
  )
  coverage
}


#' Coverage as a domain-by-scale matrix
#'
#' The same information as [coverage_table()], arranged as a logical matrix.
#' This is the form the Jaccard index is computed from.
#'
#' @param bank An item bank, see [as_item_bank()].
#' @param direct_only If `TRUE`, only direct coverage counts. The default
#'   `FALSE` counts direct and indirect coverage alike, as in Fried (2017).
#'
#' @return A logical matrix with one row per domain and one column per scale.
#'   `TRUE` means the scale covers the domain.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' coverage_matrix(bank)[1:5, ]
#' @export
coverage_matrix <- function(bank, direct_only = FALSE) {
  bank <- prepare_bank(bank)
  coverage <- coverage_table(bank)

  # Domains and scales are taken from the full bank, before any filtering, so
  # that the matrix keeps its shape when direct_only removes all entries of a
  # domain. A domain nobody measures directly is still a domain.
  domains <- unique(bank$domain)
  scales <- levels(bank$scale)

  if (direct_only) {
    coverage <- coverage[coverage$direct, ]
  }

  covered <- matrix(
    FALSE,
    nrow = length(domains),
    ncol = length(scales),
    dimnames = list(domains, scales)
  )
  row_index <- match(coverage$domain, domains)
  column_index <- match(as.character(coverage$scale), scales)
  covered[cbind(row_index, column_index)] <- TRUE
  covered
}
