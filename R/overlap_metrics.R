# Five ways to measure the content overlap of two scales.
#
# The Jaccard index is the overlap statistic of this package and stays the
# default everywhere. The other four answer slightly different questions, and
# which one a paper uses is a choice that could reasonably have gone another
# way. Offering them as an argument makes that choice visible and lets a
# multiverse analysis (multiverse_overlap()) vary it.
#
# All five start from the same coverage matrix (which scale covers which
# domain, see coverage_matrix()). Four of them use only three counts per pair
# of scales: the domains of scale A, the domains of scale B and the domains
# both cover. The item-weighted Jaccard index also counts how many items a
# scale spends on each domain.

# The metrics in the order in which they are offered. The first is the default.
overlap_metric_names <- c(
  "jaccard",
  "dice",
  "overlap_coefficient",
  "weighted_jaccard",
  "chance_z"
)

# How each metric is named in tables and figures.
overlap_metric_labels <- c(
  jaccard = "Jaccard index",
  dice = "Dice coefficient",
  overlap_coefficient = "overlap coefficient",
  weighted_jaccard = "item-weighted Jaccard index",
  chance_z = "chance-corrected z"
)


#' Overlap between every pair of scales, with a choice of metric
#'
#' The general form of [jaccard_pairs()]: the same table, with the overlap
#' measured by one of five metrics. The default, the Jaccard index, gives
#' exactly the table of [jaccard_pairs()].
#'
#' @section The five metrics:
#' For two scales A and B, let \eqn{a} and \eqn{b} be the numbers of domains
#' each covers, \eqn{s} the number of domains both cover and \eqn{N} the
#' number of domains in the whole bank.
#'
#' * `"jaccard"` (default): \eqn{s / (a + b - s)}, the shared domains as a
#'   share of all domains the two scales cover. 0 means no shared content, 1
#'   identical content.
#' * `"dice"`: \eqn{2s / (a + b)}, the shared domains as a share of the
#'   average number of domains of the two scales. It is a fixed, increasing
#'   function of the Jaccard index, \eqn{2J / (1 + J)}: it is always at
#'   least as large, and it puts the pairs of scales in exactly the same
#'   order. Every result that rests on ranks (a rank correlation, which pairs
#'   overlap most) is therefore the same as with the Jaccard index; only
#'   values and means differ.
#' * `"overlap_coefficient"`: \eqn{s / \min(a, b)}, the share of the smaller
#'   scale's domains that the other scale covers too (Szymkiewicz-Simpson).
#'   A short scale whose domains all appear in a long scale gets 1, however
#'   much more the long scale covers. Use it when the question is whether one
#'   scale is nested in another.
#' * `"weighted_jaccard"`: the item-weighted Jaccard index. Each scale is
#'   described by the share of its items that falls on each domain; an item
#'   linked to several domains splits its weight equally among them. The
#'   index is the sum over domains of the smaller share divided by the sum of
#'   the larger share (the Ruzicka similarity). Two scales that cover the same
#'   domains but spend their items differently on them get less than 1. This
#'   is closer to what a sum score does, which weights a domain by the number
#'   of its items.
#' * `"chance_z"`: the chance-corrected overlap. If each scale drew its
#'   domains at random from the \eqn{N} domains of the bank, the number of
#'   shared domains would follow a hypergeometric distribution with mean
#'   \eqn{ab / N}. The metric is the observed \eqn{s} minus that mean, in
#'   standard deviations of the distribution. 0 means as much overlap as
#'   chance alone gives, positive values more. It equals the phi correlation
#'   of the two columns of the coverage matrix times \eqn{\sqrt{N - 1}}. Unlike
#'   the other four it is not bounded by 0 and 1, and it depends on \eqn{N}:
#'   the same two scales get a different value in a bank with more domains.
#'
#' A metric is `NA` where it has no meaning: when neither scale covers a
#' domain (all metrics), when one of them covers none (overlap coefficient)
#' and when one of them covers none or all domains of the bank (chance-
#' corrected z, whose chance distribution then has no spread). Empty scales
#' happen with `direct_only = TRUE`, when all items of a scale are compound.
#'
#' @inheritParams jaccard_pairs
#' @param metric The overlap metric, one of `"jaccard"` (default), `"dice"`,
#'   `"overlap_coefficient"`, `"weighted_jaccard"` or `"chance_z"`. See the
#'   section on the five metrics.
#'
#' @return A tibble with one row per pair of scales and the columns
#'   `scale_a`, `scale_b`, `n_shared`, `n_union`, a column named after the
#'   metric (for example `jaccard` or `dice`) with its value, `construct_a`,
#'   `construct_b` and `same_construct`. `n_shared` and `n_union` always
#'   count domains, also for the item-weighted metric.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' overlap_pairs(bank)
#' overlap_pairs(bank, metric = "overlap_coefficient")
#'
#' # Dice orders the pairs exactly as the Jaccard index does.
#' jaccard <- overlap_pairs(bank, metric = "jaccard")$jaccard
#' dice <- overlap_pairs(bank, metric = "dice")$dice
#' cor(jaccard, dice, method = "spearman")
#' @export
overlap_pairs <- function(bank,
                          metric = c("jaccard", "dice", "overlap_coefficient",
                                     "weighted_jaccard", "chance_z"),
                          direct_only = FALSE) {
  metric <- match.arg(metric)
  bank <- prepare_bank(bank, min_scales = 2)
  covered <- coverage_matrix(bank, direct_only = direct_only)
  scales <- colnames(covered)

  # combn() lists every unordered pair once: (1,2), (1,3), ..., (k-1,k).
  pair_index <- utils::combn(length(scales), 2)
  n_pairs <- ncol(pair_index)

  # The three counts every metric starts from. sum() of a logical vector is
  # an integer, so the counts stay integers, as in earlier versions.
  n_domains_of_scale <- colSums(covered)
  n_shared <- integer(n_pairs)
  n_union <- integer(n_pairs)
  for (pair in seq_len(n_pairs)) {
    covered_a <- covered[, pair_index[1, pair]]
    covered_b <- covered[, pair_index[2, pair]]
    n_shared[pair] <- sum(covered_a & covered_b)
    n_union[pair] <- sum(covered_a | covered_b)
  }
  n_domains_a <- unname(n_domains_of_scale[pair_index[1, ]])
  n_domains_b <- unname(n_domains_of_scale[pair_index[2, ]])

  if (metric == "weighted_jaccard") {
    item_weights <- build_item_weights(bank, direct_only = direct_only)
    overlap <- compute_weighted_jaccard(item_weights, pair_index)
  } else {
    overlap <- compute_count_metric(
      metric = metric,
      n_shared = n_shared,
      n_union = n_union,
      n_domains_a = n_domains_a,
      n_domains_b = n_domains_b,
      n_domains_total = nrow(covered)
    )
  }

  # Look up the construct of each scale. match() on the first row of each
  # scale is enough because as_item_bank() guarantees one construct per scale.
  construct_of_scale <- bank$construct[match(scales, as.character(bank$scale))]
  construct_a <- construct_of_scale[pair_index[1, ]]
  construct_b <- construct_of_scale[pair_index[2, ]]

  pairs <- dplyr::tibble(
    scale_a = scales[pair_index[1, ]],
    scale_b = scales[pair_index[2, ]],
    n_shared = n_shared,
    n_union = n_union,
    overlap = overlap,
    construct_a = construct_a,
    construct_b = construct_b,
    same_construct = construct_a == construct_b
  )
  # The value column is named after the metric, so that a table never shows
  # a Dice coefficient under the name of another metric.
  names(pairs)[names(pairs) == "overlap"] <- metric
  pairs
}


#' Overlap between every pair of scales, as a matrix, with a choice of metric
#'
#' The general form of [jaccard_matrix()]. The default, the Jaccard index,
#' gives exactly the matrix of [jaccard_matrix()].
#'
#' @inheritParams overlap_pairs
#'
#' @return A symmetric numeric matrix with one row and one column per scale.
#'   The diagonal is 1 for the four similarity metrics: a scale shares all of
#'   its content with itself. For `"chance_z"` the diagonal is `NA`, because
#'   the chance-corrected overlap of a scale with itself has no meaning as an
#'   overlap between two scales.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' round(overlap_matrix(bank, metric = "weighted_jaccard"), 2)
#' @export
overlap_matrix <- function(bank,
                           metric = c("jaccard", "dice", "overlap_coefficient",
                                      "weighted_jaccard", "chance_z"),
                           direct_only = FALSE) {
  metric <- match.arg(metric)
  bank <- prepare_bank(bank, min_scales = 2)
  pairs <- overlap_pairs(bank, metric = metric, direct_only = direct_only)
  scales <- levels(bank$scale)

  overlap <- matrix(
    NA_real_,
    nrow = length(scales),
    ncol = length(scales),
    dimnames = list(scales, scales)
  )
  if (metric != "chance_z") {
    diag(overlap) <- 1
  }

  # Fill both triangles from the long table, so that the matrix and the table
  # can never disagree.
  row_index <- match(pairs$scale_a, scales)
  column_index <- match(pairs$scale_b, scales)
  overlap[cbind(row_index, column_index)] <- pairs[[metric]]
  overlap[cbind(column_index, row_index)] <- pairs[[metric]]
  overlap
}


# ---- internal helpers --------------------------------------------------------

#' Check a vector of metric names
#'
#' @param metrics A character vector.
#' @return The vector without duplicates. Stops with the list of valid names
#'   when a name is unknown.
#' @noRd
check_metrics <- function(metrics) {
  if (!is.character(metrics) || length(metrics) == 0) {
    stop("`metrics` must be a character vector of metric names.", call. = FALSE)
  }
  unknown_metrics <- setdiff(metrics, overlap_metric_names)
  if (length(unknown_metrics) > 0) {
    stop(
      "Unknown metric(s): ", paste(unknown_metrics, collapse = ", "),
      ". Choose from: ", paste(overlap_metric_names, collapse = ", "), ".",
      call. = FALSE
    )
  }
  unique(metrics)
}


#' Compute one of the four count-based metrics
#'
#' @param metric `"jaccard"`, `"dice"`, `"overlap_coefficient"` or
#'   `"chance_z"`.
#' @param n_shared,n_union Domains both scales cover, and domains at least one
#'   of them covers, one value per pair.
#' @param n_domains_a,n_domains_b Domains of each scale, one value per pair.
#' @param n_domains_total Domains in the whole bank (one number).
#' @return A numeric vector, one value per pair, `NA` where the metric has no
#'   meaning (see overlap_pairs()).
#' @noRd
compute_count_metric <- function(metric,
                                 n_shared,
                                 n_union,
                                 n_domains_a,
                                 n_domains_b,
                                 n_domains_total) {
  if (metric == "jaccard") {
    # 0 / 0 has no meaning: two scales without any domain.
    return(ifelse(n_union == 0, NA_real_, n_shared / n_union))
  }

  if (metric == "dice") {
    n_domains_sum <- n_domains_a + n_domains_b
    return(ifelse(n_domains_sum == 0, NA_real_, 2 * n_shared / n_domains_sum))
  }

  if (metric == "overlap_coefficient") {
    # An empty scale is nested in every other scale, which says nothing.
    n_domains_smaller <- pmin(n_domains_a, n_domains_b)
    return(ifelse(n_domains_smaller == 0, NA_real_, n_shared / n_domains_smaller))
  }

  # chance_z. Under the chance model scale A covers its a domains and scale B
  # draws its b domains at random from all N; the number of shared domains is
  # then hypergeometric.
  # Fork: N is the number of domains of the bank that is passed in. A bank
  # with more domains makes chance overlap smaller and z larger. The
  # alternative, a fixed reference list of domains, would need a list the
  # package does not have.
  n_total <- n_domains_total
  expected_shared <- n_domains_a * n_domains_b / n_total
  variance_shared <- n_domains_a * n_domains_b *
    (n_total - n_domains_a) * (n_total - n_domains_b) /
    (n_total^2 * (n_total - 1))
  # A scale that covers no domain or every domain shares a fixed number of
  # domains with any other scale: the chance distribution has no spread.
  has_spread <- n_total > 1 & variance_shared > 0
  z <- rep(NA_real_, length(n_shared))
  z[has_spread] <- (n_shared[has_spread] - expected_shared[has_spread]) /
    sqrt(variance_shared[has_spread])
  z
}


#' How each scale spreads its items over the domains
#'
#' The input of the item-weighted Jaccard index. Each item has a weight of 1
#' within its scale, split equally among the domains it is linked to.
#'
#' Fork: a compound item splits its weight among its domains. The
#' alternative, a full weight on each of its domains, would count a compound
#' item several times and let scales with many compound items look larger
#' than they are.
#'
#' Fork: with `direct_only = TRUE` only direct links carry weight, and an
#' item without a direct link drops out. That matches what `direct_only`
#' does to the coverage matrix.
#'
#' @param bank A prepared item bank.
#' @param direct_only Count only direct links?
#' @return A numeric matrix with one row per domain and one column per scale,
#'   in the order of coverage_matrix(). Each column sums to 1, or to 0 for a
#'   scale without any counted link.
#' @noRd
build_item_weights <- function(bank, direct_only) {
  domains <- unique(bank$domain)
  scales <- levels(bank$scale)

  links <- bank[, c("scale", "item_id", "domain", "direct")]
  if (direct_only) {
    links <- links[links$direct, ]
  }
  scale_of_link <- as.character(links$scale)

  # Item ids are only unique within a scale, so the key holds both.
  item_key <- paste(scale_of_link, links$item_id, sep = "\u001f")
  n_links_of_item <- as.numeric(table(item_key)[item_key])
  n_items_of_scale <- tapply(item_key, scale_of_link, function(keys) length(unique(keys)))
  link_weight <- 1 / n_links_of_item / as.numeric(n_items_of_scale[scale_of_link])

  weights <- matrix(
    0,
    nrow = length(domains),
    ncol = length(scales),
    dimnames = list(domains, scales)
  )
  for (link in seq_along(link_weight)) {
    row <- links$domain[link]
    column <- scale_of_link[link]
    weights[row, column] <- weights[row, column] + link_weight[link]
  }
  weights
}


#' Item-weighted Jaccard index of every pair of scales
#'
#' @param item_weights Matrix from build_item_weights().
#' @param pair_index Two-row matrix of column numbers, as from utils::combn().
#' @return A numeric vector, one value per pair, `NA` when both scales carry
#'   no weight at all.
#' @noRd
compute_weighted_jaccard <- function(item_weights, pair_index) {
  n_pairs <- ncol(pair_index)
  weighted_jaccard <- numeric(n_pairs)
  for (pair in seq_len(n_pairs)) {
    weights_a <- item_weights[, pair_index[1, pair]]
    weights_b <- item_weights[, pair_index[2, pair]]
    sum_of_larger <- sum(pmax(weights_a, weights_b))
    sum_of_smaller <- sum(pmin(weights_a, weights_b))
    weighted_jaccard[pair] <- if (sum_of_larger == 0) {
      NA_real_
    } else {
      sum_of_smaller / sum_of_larger
    }
  }
  weighted_jaccard
}
