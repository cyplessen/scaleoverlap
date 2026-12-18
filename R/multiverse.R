# A multiverse of content overlap.
#
# How much a set of scales overlaps depends on choices that could reasonably
# have gone another way: how fine the coding is, how compound items count,
# which overlap metric is used and how the pairs are summarised.
# multiverse_overlap() crosses these choices and computes the overlap under
# every combination (a specification), so that a claim such as "the overlap
# is low" can be checked against all of them, not only against the one the
# authors happened to pick.
#
# Only choices whose alternatives are equally defensible answers to the same
# question belong in it (Del Giudice and Gangestad, 2021). Three kinds of
# choice are therefore kept out:
# * The set of scales is the question: another set is another multiverse.
# * The coder: the consensus of two raters is best practice, and a single
#   rater or a language model is a less reliable version of it, not an
#   equally good alternative. Coders are compared in compare_codings().
# * Choices that answer another question or add nothing: a coding as coarse
#   as a few broad themes, the overlap coefficient (nesting) and the Dice
#   coefficient (a fixed function of the Jaccard index). The function cannot
#   tell these apart from the others; the documentation and the article say
#   which to leave out and why.
#
# The functions in this file:
# * multiverse_overlap(): the specifications and their overlap.
# * summarise_multiverse(): per metric, the main specification next to the
#   median over all specifications and the interval that holds most of them.
# * summarise_sensitivity(): the main specification and every specification
#   that changes one choice only (the classic sensitivity analysis).
# * summarise_pair_stability(): which pairs of scales stay among the most or
#   least overlapping across all specifications and metrics.
# * plot_specification_curve() and plot_multiverse_summary() (in
#   plot_specification_curve.R).

# The dimensions of a specification, in the order of the specification grid
# and of every table. The labels are used in figures.
multiverse_dimensions <- c(
  granularity = "Granularity",
  direct_only = "Coverage",
  metric = "Metric",
  aggregation = "Summary over pairs"
)


#' Content overlap under many specifications (a multiverse)
#'
#' Computes the overlap of one set of scales, in its consensus coding, under
#' every combination of the choices given: coding granularity, how compound
#' items count, overlap metric and the summary over pairs. Each combination
#' is one specification. The result has one row per specification, so that
#' a claim can be checked against all of them, and one row per pair of
#' scales and specification, so that every number can be traced.
#'
#' The first value of every choice is the main specification: the first
#' granularity, the first value of `direct_only`, the first metric and the
#' first summary. It is specification 1.
#'
#' @section Which choices belong in a multiverse:
#' A multiverse is informative only when its paths are equally defensible
#' answers to one question (Del Giudice and Gangestad, 2021). A choice whose
#' alternatives ask another question, or whose alternatives are worse rather
#' than different, does not widen the uncertainty of the answer; it mixes
#' answers to other questions, or worse answers, into it. For content
#' overlap this means:
#'
#' * **The set of scales is the question** (see the next section).
#' * **Coders are not a choice.** The consensus of two raters is best
#'   practice. One rater alone, or a language model, is a less reliable
#'   version of it, not an equally good alternative. Pass the consensus
#'   coding and compare the coders in a reliability check with
#'   [compare_codings()].
#' * **Granularity: levels that each define "the same content"
#'   defensibly**, such as strict codes (identical content) and symptom
#'   domains. A level as coarse as a handful of broad themes asks whether
#'   two scales touch the same area, and with so few codes much of its
#'   overlap is what chance gives (the chance-corrected z shows how much).
#'   Report it apart.
#' * **Metrics: the Jaccard index, the item-weighted Jaccard index and the
#'   chance-corrected z** read the same overlap three ways, each with its
#'   own curve. The overlap coefficient answers another question (is the
#'   smaller scale nested in the larger?), and the Dice coefficient is a
#'   fixed function of the Jaccard index that adds no path of its own. Both
#'   stay available in [overlap_pairs()]; report them apart.
#'
#' The function cannot check any of this: it computes the choices it is
#' given.
#'
#' @section One set of scales, one question:
#' The set of scales is not a choice of the multiverse. Which scales are
#' compared is the question itself: the overlap of all scales used in a
#' field, of the scales of one older review or of the self-report scales
#' only are three different quantities, and a curve that mixed them would
#' show differences between questions as if they were the uncertainty of
#' one answer. So `scales` takes one set. For another question, call
#' `multiverse_overlap()` again with that set; see the article "Check how
#' much the overlap depends on your choices" for an example.
#'
#' Leaving out one scale at a time is a different check again: it asks how
#' much the answer rests on a single scale. Do it with
#' [summarise_overlap()] in a loop, outside the multiverse.
#'
#' @section Codings:
#' `codings` is a named list of item banks, one per granularity, for
#' example `list(domain = domain_bank, strict = strict_bank)`. Every bank
#' is the consensus coding of the same items at that granularity. A single
#' item bank is also accepted; its granularity is then called `"as coded"`.
#'
#' @section Comparing metrics:
#' The metrics are on different scales: the item-weighted Jaccard index can
#' be above or below the Jaccard index of the same pair, and the
#' chance-corrected z is not bounded by 0 and 1. A difference between
#' specifications that differ in their metric is therefore no sign of
#' instability. Compare values within a metric ([summarise_multiverse()],
#' one specification curve per metric with [plot_specification_curve()],
#' all metrics side by side with [plot_multiverse_summary()]) and use ranks
#' to compare across metrics ([summarise_pair_stability()]).
#'
#' @references Del Giudice, M., & Gangestad, S. W. (2021). A traveler's
#'   guide to the multiverse: Promises, pitfalls, and a framework for the
#'   evaluation of analytic decisions. *Advances in Methods and Practices in
#'   Psychological Science*, 4(1). \doi{10.1177/2515245920954925}
#'
#' @param codings A named list of item banks, one per granularity (see the
#'   section on codings), or one item bank.
#' @param scales The scales to compare: a character vector of at least two
#'   scale names, each in every bank. `NULL` (the default) takes the scales
#'   of the first bank; every other bank must hold them too. Scales of a
#'   bank that are not in the set are left out.
#' @param metrics Overlap metrics, see [overlap_pairs()]. Default
#'   `"jaccard"`.
#' @param direct_only One or both of `FALSE` (direct and indirect coverage
#'   count alike, the default) and `TRUE` (only direct coverage counts), see
#'   [coverage_matrix()].
#' @param aggregation How the pairs of a specification are summarised in one
#'   number: `"mean"` (default), `"median"` or both.
#'
#' @return A list with three elements:
#'
#'   * `specifications`: a tibble with one row per specification, with
#'     `specification_id`, the four choices (`granularity`, `direct_only`,
#'     `metric`, `aggregation`; factors keep the order given, so the main
#'     specification's values are the first levels),
#'     `n_scales`, `n_domains` (domains among the scales of the set),
#'     `n_pairs`, `n_pairs_missing` (pairs whose metric is `NA`), `overlap`
#'     (the mean or median of the metric over the pairs), `min_overlap` and
#'     `max_overlap`.
#'   * `pairs`: a tibble with one row per pair of scales and specification,
#'     with `specification_id`, `scale_a`, `scale_b` and `overlap` (the
#'     value of the metric for that pair).
#'   * `scales`: the names of the scales compared.
#'
#' @examples
#' bank <- example_item_bank("depression")
#'
#' # A second granularity: early, middle and late insomnia as one domain.
#' insomnia <- c("Early insomnia", "Middle insomnia", "Late insomnia")
#' coarser <- bank
#' coarser$domain[coarser$domain %in% insomnia] <- "Insomnia"
#' # An item on two kinds of insomnia now has the same link twice.
#' coarser <- coarser[!duplicated(coarser[, c("scale", "item_id", "domain")]), ]
#'
#' metrics <- c("jaccard", "weighted_jaccard", "chance_z")
#' multiverse <- multiverse_overlap(
#'   codings = list(symptoms = bank, insomnia_merged = coarser),
#'   metrics = metrics,
#'   direct_only = c(FALSE, TRUE)
#' )
#' multiverse$specifications
#'
#' # Another question, so another multiverse: the self-report scales only.
#' self_report <- c("PHQ-9", "BDI", "CES-D", "SDS")
#' multiverse_self_report <- multiverse_overlap(
#'   codings = list(symptoms = bank, insomnia_merged = coarser),
#'   scales = self_report,
#'   metrics = metrics,
#'   direct_only = c(FALSE, TRUE)
#' )
#' summarise_multiverse(multiverse_self_report)
#' @export
multiverse_overlap <- function(codings,
                               scales = NULL,
                               metrics = "jaccard",
                               direct_only = FALSE,
                               aggregation = "mean") {
  codings <- check_codings(codings)
  metrics <- check_metrics(metrics)
  direct_only <- check_direct_only_choices(direct_only)
  aggregation <- check_aggregation(aggregation)
  scales <- check_scales(scales, codings)

  grid <- build_specification_grid(
    codings = codings,
    metrics = metrics,
    direct_only = direct_only,
    aggregation = aggregation
  )

  n_specifications <- nrow(grid)
  specification_results <- vector("list", n_specifications)
  pair_results <- vector("list", n_specifications)

  # One specification at a time. A loop is slower than clever caching, but
  # every row of the result can be traced to exactly one call of
  # overlap_pairs() on exactly one bank.
  for (specification in seq_len(n_specifications)) {
    # The choices are factors in the grid. A factor used as a list index
    # would pick by its internal number, not by its name, hence as.character().
    granularity <- as.character(grid$granularity[specification])
    metric <- as.character(grid$metric[specification])
    aggregation_of_row <- as.character(grid$aggregation[specification])

    bank <- codings[[granularity]]
    bank <- keep_scales(bank, scales)

    pairs <- overlap_pairs(
      bank,
      metric = metric,
      direct_only = grid$direct_only[specification]
    )
    pair_values <- pairs[[metric]]

    specification_results[[specification]] <- dplyr::tibble(
      n_scales = nlevels(bank$scale),
      n_domains = length(unique(bank$domain)),
      n_pairs = length(pair_values),
      n_pairs_missing = sum(is.na(pair_values)),
      overlap = summarise_pair_values(pair_values, aggregation_of_row),
      min_overlap = min_or_na(pair_values),
      max_overlap = max_or_na(pair_values)
    )
    pair_results[[specification]] <- dplyr::tibble(
      specification_id = grid$specification_id[specification],
      scale_a = pairs$scale_a,
      scale_b = pairs$scale_b,
      overlap = pair_values
    )
  }

  specifications <- dplyr::bind_cols(
    dplyr::as_tibble(grid),
    dplyr::bind_rows(specification_results)
  )
  list(
    specifications = specifications,
    pairs = dplyr::bind_rows(pair_results),
    scales = scales
  )
}


#' The overlap over all specifications, next to the main specification
#'
#' One number per metric for the whole multiverse: the median of the
#' overlap over all specifications, with the interval that holds the middle
#' `interval` of them. Next to it stands the main specification and where it
#' falls among the others, so that a reader sees whether the number reported
#' is typical of the choices that could have been made or sits at one end.
#'
#' @section Why the median, and why no confidence interval:
#' The median over specifications does not move when a few specifications
#' are extreme, such as a strict coding of two short scales that share
#' nothing. The interval is a range of specifications, not a confidence
#' interval: the specifications are not a random sample of anything, so
#' there is no sampling error to put a bound on. It says how far the
#' choices alone move the result.
#'
#' Fork: every specification counts once. The median therefore depends on
#' how many values each choice was given: a choice with three values fills
#' more specifications than a choice with two, and the median leans towards
#' it. The alternative is to give every value of a choice the same weight. Use `by` (for example `by = "granularity"`) to
#' see the values of a choice apart, which avoids the question.
#'
#' @section Across metrics:
#' The metrics are on different scales (see [overlap_pairs()]), so their
#' values are not pooled into one number: a median over Jaccard indices and
#' z values would mean nothing. Two things are on a common scale and can be
#' compared across metrics: `main_percentile`, the position of the main
#' specification within the multiverse of its metric, and the rank of every
#' pair of scales, which [summarise_pair_stability()] pools over all
#' metrics.
#'
#' @param multiverse The result of [multiverse_overlap()].
#' @param interval The share of specifications in the middle of the
#'   interval. Default 0.9: from the 5th to the 95th percentile.
#' @param by Optional: names of choices to summarise separately, for example
#'   `"granularity"`. Default `NULL`: one row per metric.
#'
#' @return A tibble with one row per metric (and per value of the choices in
#'   `by`), with `metric`, the choices in `by`, `n_specifications`
#'   (specifications with a value), `main` (the overlap of the main
#'   specification, `NA` in rows without it), `median`, `lower` and `upper`
#'   (the interval), `min`, `max` and `main_percentile` (share of
#'   specifications whose overlap is below the main specification's, ties
#'   counted half).
#'
#' @examples
#' bank <- example_item_bank("depression")
#' multiverse <- multiverse_overlap(
#'   codings = bank,
#'   metrics = c("jaccard", "weighted_jaccard", "chance_z"),
#'   direct_only = c(FALSE, TRUE),
#'   aggregation = c("mean", "median")
#' )
#' summarise_multiverse(multiverse)
#' summarise_multiverse(multiverse, by = "direct_only")
#' @export
summarise_multiverse <- function(multiverse, interval = 0.9, by = NULL) {
  specifications <- check_multiverse(multiverse)$specifications
  check_interval(interval)
  by <- check_by(by)

  # The main specification is row 1, as in multiverse_overlap(); for each
  # metric it is the first specification of that metric.
  main_ids <- tapply(
    specifications$specification_id,
    as.character(specifications$metric),
    min
  )

  group_columns <- c("metric", by)
  groups <- unique(specifications[, group_columns, drop = FALSE])
  # Keep the order of the factor levels: the main specification's values
  # come first.
  group_order <- do.call(order, lapply(groups, function(column) {
    if (is.factor(column)) as.integer(column) else column
  }))
  groups <- groups[group_order, , drop = FALSE]

  rows <- vector("list", nrow(groups))
  for (group in seq_len(nrow(groups))) {
    in_group <- rep(TRUE, nrow(specifications))
    for (column in group_columns) {
      in_group <- in_group &
        as.character(specifications[[column]]) == as.character(groups[[column]][group])
    }
    of_group <- specifications[in_group, ]
    values <- of_group$overlap[!is.na(of_group$overlap)]

    metric <- as.character(groups$metric[group])
    main_row <- of_group$specification_id == main_ids[[metric]]
    main_value <- if (any(main_row)) of_group$overlap[main_row] else NA_real_

    ensemble <- compute_ensemble(values, interval)
    rows[[group]] <- dplyr::tibble(
      n_specifications = length(values),
      main = main_value,
      median = ensemble$median,
      lower = ensemble$lower,
      upper = ensemble$upper,
      min = min_or_na(values),
      max = max_or_na(values),
      main_percentile = compute_percentile_of(main_value, values)
    )
  }

  dplyr::bind_cols(
    dplyr::as_tibble(groups),
    dplyr::bind_rows(rows)
  )
}


#' The main specification and every specification that changes one choice
#'
#' The sensitivity analysis in its classic form: start from the main
#' specification and change one choice at a time, keeping all others as
#' they are. It is a small part of the multiverse and the part most papers
#' report in a table.
#'
#' @param multiverse The result of [multiverse_overlap()].
#'
#' @return The rows of `multiverse$specifications` that are the main
#'   specification or differ from it in exactly one choice, with two columns
#'   added in front: `changed` (the label of the choice that differs, or
#'   `"Main specification"`) and `changed_to` (its value in that row).
#'
#' @examples
#' bank <- example_item_bank("depression")
#' multiverse <- multiverse_overlap(
#'   codings = bank,
#'   metrics = c("jaccard", "chance_z"),
#'   direct_only = c(FALSE, TRUE),
#'   aggregation = c("mean", "median")
#' )
#' summarise_sensitivity(multiverse)
#' @export
summarise_sensitivity <- function(multiverse) {
  specifications <- check_multiverse(multiverse)$specifications
  dimensions <- names(multiverse_dimensions)

  # The main specification is the first row: every choice at its first value.
  main <- specifications[1, ]

  # For each row and each choice: does the row differ from the main
  # specification? as.character() makes factors and logicals comparable.
  differs <- matrix(
    FALSE,
    nrow = nrow(specifications),
    ncol = length(dimensions),
    dimnames = list(NULL, dimensions)
  )
  for (dimension in dimensions) {
    differs[, dimension] <- as.character(specifications[[dimension]]) !=
      as.character(main[[dimension]])
  }
  n_changes <- rowSums(differs)
  keep <- n_changes <= 1

  sensitivity <- specifications[keep, ]
  changed_dimension <- apply(
    differs[keep, , drop = FALSE],
    1,
    function(row) if (any(row)) dimensions[row] else NA_character_
  )
  changed_to <- rep(NA_character_, nrow(sensitivity))
  for (row in seq_len(nrow(sensitivity))) {
    if (!is.na(changed_dimension[row])) {
      changed_to[row] <- describe_choice(
        changed_dimension[row],
        sensitivity[[changed_dimension[row]]][row]
      )
    }
  }
  changed <- unname(multiverse_dimensions[changed_dimension])
  changed[is.na(changed)] <- "Main specification"

  sensitivity <- dplyr::bind_cols(
    dplyr::tibble(changed = changed, changed_to = changed_to),
    sensitivity
  )
  # The main specification first, then the choices in the order of the
  # grid (coding, coverage, metric, summary), so that the table reads
  # like the list of choices in a methods section.
  dimension_order <- match(changed_dimension, dimensions)
  dimension_order[is.na(dimension_order)] <- 0
  sensitivity[order(dimension_order, sensitivity$specification_id), ]
}


#' Which pairs of scales stay among the most and least overlapping
#'
#' Across a multiverse the values of a pair change, but a robust finding is
#' a pair that stays among the most (or least) overlapping pairs whatever
#' the choices. This function ranks the pairs within each specification and
#' counts how often each pair is in the top or bottom share.
#'
#' Ranks are compared, not values, so specifications with different metrics
#' can be pooled: a pair at the top under the Jaccard index and at the top
#' under the chance-corrected z is at the top twice. This is the summary of
#' a multiverse that is on a common scale across metrics.
#'
#' All specifications of one multiverse compare the same scales (see
#' [multiverse_overlap()]), so a pair in the top tenth of one specification
#' and in the top tenth of another is in the top of the same set of pairs.
#'
#' Fork: pairs tied with the pair at the cut count as in. With many ties,
#' as with the Jaccard index of short scales, more than `share` of the pairs
#' can then be in the top. The alternative, breaking ties at random, would
#' make the result depend on a seed.
#'
#' @param multiverse The result of [multiverse_overlap()].
#' @param share The share of pairs that counts as the top and as the
#'   bottom of a specification. Default 0.1 (the top and bottom tenth).
#'
#' @return A tibble with one row per pair of scales (the two names in
#'   alphabetical order, so that a pair is the same whichever bank listed it
#'   first), sorted from the most to the least overlapping, with
#'   `n_specifications` (specifications in which the pair has a value),
#'   `share_top` and `share_bottom` (share of these specifications in which
#'   the pair is in the top or bottom share) and `median_percentile` (median
#'   over specifications of the pair's percentile rank within its
#'   specification: 0 the lowest pair, 1 the highest).
#'
#' @examples
#' bank <- example_item_bank("depression")
#' multiverse <- multiverse_overlap(
#'   codings = bank,
#'   metrics = c("jaccard", "weighted_jaccard", "chance_z"),
#'   direct_only = c(FALSE, TRUE)
#' )
#' summarise_pair_stability(multiverse)
#' @export
summarise_pair_stability <- function(multiverse, share = 0.1) {
  multiverse <- check_multiverse(multiverse)
  if (!is.numeric(share) || length(share) != 1 || share <= 0 || share >= 0.5) {
    stop("`share` must be one number above 0 and below 0.5.", call. = FALSE)
  }
  pairs <- multiverse$pairs
  pairs <- pairs[!is.na(pairs$overlap), ]

  # The same pair, whichever scale a bank listed first.
  first_scale <- ifelse(pairs$scale_a <= pairs$scale_b, pairs$scale_a, pairs$scale_b)
  second_scale <- ifelse(pairs$scale_a <= pairs$scale_b, pairs$scale_b, pairs$scale_a)
  pairs$scale_a <- first_scale
  pairs$scale_b <- second_scale

  # Rank within each specification.
  pairs$in_top <- FALSE
  pairs$in_bottom <- FALSE
  pairs$percentile <- NA_real_
  for (specification_id in unique(pairs$specification_id)) {
    rows <- which(pairs$specification_id == specification_id)
    values <- pairs$overlap[rows]
    n_values <- length(values)
    n_in_share <- ceiling(share * n_values)

    top_cut <- sort(values, decreasing = TRUE)[n_in_share]
    bottom_cut <- sort(values)[n_in_share]
    pairs$in_top[rows] <- values >= top_cut
    pairs$in_bottom[rows] <- values <= bottom_cut

    # Percentile rank: 0 for the lowest pair, 1 for the highest; ties share
    # their average rank. One pair alone has no rank.
    if (n_values > 1) {
      pairs$percentile[rows] <- (rank(values, ties.method = "average") - 1) /
        (n_values - 1)
    }
  }

  by_pair <- dplyr::group_by(pairs, .data$scale_a, .data$scale_b)
  stability <- dplyr::summarise(
    by_pair,
    n_specifications = dplyr::n(),
    share_top = mean(.data$in_top),
    share_bottom = mean(.data$in_bottom),
    median_percentile = stats::median(.data$percentile, na.rm = TRUE),
    .groups = "drop"
  )
  dplyr::arrange(
    stability,
    dplyr::desc(.data$median_percentile),
    dplyr::desc(.data$share_top),
    .data$scale_a,
    .data$scale_b
  )
}


# ---- internal helpers --------------------------------------------------------

#' Build the grid of specifications
#'
#' One row per combination of the choices. The first value of every choice
#' comes first, so row 1 is the main specification. The granularity varies
#' slowest, the summary over pairs fastest.
#'
#' @param codings Checked codings (named list of banks).
#' @param metrics,direct_only,aggregation Checked choices.
#' @return A data frame with `specification_id` and one column per choice;
#'   the choices are factors with the levels in the order given, except
#'   `direct_only`, which is logical.
#' @noRd
build_specification_grid <- function(codings, metrics, direct_only, aggregation) {
  # expand.grid() varies its first argument fastest, so the arguments are
  # given from the fastest to the slowest.
  grid <- expand.grid(
    aggregation = aggregation,
    metric = metrics,
    direct_only = direct_only,
    granularity = names(codings),
    KEEP.OUT.ATTRS = FALSE,
    stringsAsFactors = FALSE
  )

  data.frame(
    specification_id = seq_len(nrow(grid)),
    granularity = factor(grid$granularity, levels = names(codings)),
    direct_only = grid$direct_only,
    metric = factor(grid$metric, levels = metrics),
    aggregation = factor(grid$aggregation, levels = aggregation),
    stringsAsFactors = FALSE
  )
}


#' Check the codings and bring them into one form
#'
#' @param codings A named list of item banks, one per granularity, or one
#'   bank.
#' @return A named list of prepared item banks.
#' @noRd
check_codings <- function(codings) {
  # One bank alone is one coding.
  if (is.data.frame(codings)) {
    return(list(`as coded` = prepare_bank(codings, min_scales = 2)))
  }

  form_message <- paste0(
    "`codings` must be one item bank or a named list of item banks, one per ",
    "granularity: list(domain = domain_bank, strict = strict_bank)."
  )
  if (!is.list(codings) || length(codings) == 0 || !has_unique_names(codings)) {
    stop(form_message, call. = FALSE)
  }
  for (granularity in names(codings)) {
    coding <- codings[[granularity]]
    # A list of banks under one granularity is the form of an earlier
    # version, with coders as a choice. Coders are not a choice of the
    # multiverse, so this says what to do instead.
    if (is.list(coding) && !is.data.frame(coding)) {
      stop(
        "`codings` takes one bank per granularity, the consensus coding. ",
        "Coders are not a choice of the multiverse: one rater alone or a ",
        "language model is a less reliable version of the consensus, not an ",
        "equally good alternative. Compare coders with compare_codings().",
        call. = FALSE
      )
    }
    if (!is.data.frame(coding)) {
      stop(form_message, call. = FALSE)
    }
    codings[[granularity]] <- prepare_bank(coding, min_scales = 2)
  }
  codings
}


#' Does a list have names, all different and none empty?
#'
#' @param x A list.
#' @return `TRUE` or `FALSE`.
#' @noRd
has_unique_names <- function(x) {
  list_names <- names(x)
  !is.null(list_names) && !anyNA(list_names) && all(list_names != "") &&
    !anyDuplicated(list_names)
}


#' Check the set of scales against every bank
#'
#' @param scales A character vector of scale names, or `NULL` for the scales
#'   of the first bank.
#' @param codings Checked codings.
#' @return The names of the scales, in the order of the first bank.
#' @noRd
check_scales <- function(scales, codings) {
  first_bank <- codings[[1]]
  first_bank_scales <- levels(first_bank$scale)

  # Fork: without a set, the scales of the first bank (the main coding) are
  # the question, and every other bank must hold them. The alternative, all
  # scales of each bank, would let a bank with one scale more or less
  # answer another question unnoticed.
  if (is.null(scales)) {
    scales <- first_bank_scales
  }
  if (!is.character(scales) || anyNA(scales)) {
    stop(
      "`scales` must be a character vector of scale names, for example ",
      "c(\"PHQ-9\", \"BDI\", \"HRSD\"). For several sets of scales, call ",
      "multiverse_overlap() once per set: each set is its own question.",
      call. = FALSE
    )
  }
  scales <- unique(scales)
  if (length(scales) < 2) {
    stop("`scales` needs at least two scales.", call. = FALSE)
  }

  # A scale missing from one bank would silently shrink the set for that
  # coding only, and the codings would no longer be compared on the same
  # scales. So it stops instead.
  for (granularity in names(codings)) {
    bank_scales <- levels(codings[[granularity]]$scale)
    missing_scales <- setdiff(scales, bank_scales)
    if (length(missing_scales) > 0) {
      stop(
        "Scales missing from the bank of granularity `", granularity, "`: ",
        paste(missing_scales, collapse = ", "), ". Every bank must hold ",
        "every scale compared.",
        call. = FALSE
      )
    }
  }

  # The order of the first bank, which is the order of the pairs.
  c(intersect(first_bank_scales, scales), setdiff(scales, first_bank_scales))
}


#' Check the values of direct_only
#'
#' @param direct_only A logical vector.
#' @return The vector without duplicates.
#' @noRd
check_direct_only_choices <- function(direct_only) {
  if (!is.logical(direct_only) || length(direct_only) == 0 || anyNA(direct_only)) {
    stop("`direct_only` must be FALSE, TRUE or c(FALSE, TRUE).", call. = FALSE)
  }
  unique(direct_only)
}


#' Check the summaries over pairs
#'
#' @param aggregation A character vector.
#' @return The vector without duplicates.
#' @noRd
check_aggregation <- function(aggregation) {
  valid <- c("mean", "median")
  if (!is.character(aggregation) || length(aggregation) == 0 ||
      !all(aggregation %in% valid)) {
    stop("`aggregation` must be \"mean\", \"median\" or both.", call. = FALSE)
  }
  unique(aggregation)
}


#' Check that an object is the result of multiverse_overlap()
#'
#' @param multiverse An object.
#' @return The object, unchanged.
#' @noRd
check_multiverse <- function(multiverse) {
  is_multiverse <- is.list(multiverse) &&
    all(c("specifications", "pairs") %in% names(multiverse)) &&
    is.data.frame(multiverse$specifications) &&
    is.data.frame(multiverse$pairs) &&
    all(c("specification_id", names(multiverse_dimensions), "overlap") %in%
      names(multiverse$specifications))
  if (!is_multiverse) {
    stop("`multiverse` must be the result of multiverse_overlap().", call. = FALSE)
  }
  multiverse
}


#' Keep some scales of a bank
#'
#' @param bank A prepared item bank.
#' @param scales Names of the scales to keep, or `NULL` for all.
#' @return The bank with only these scales; the factor levels keep the
#'   order of the bank.
#' @noRd
keep_scales <- function(bank, scales) {
  if (is.null(scales)) {
    return(bank)
  }
  bank <- bank[bank$scale %in% scales, ]
  bank$scale <- droplevels(bank$scale)
  bank
}


#' Summarise the values of the pairs of one specification
#'
#' @param values Numeric vector, one value per pair.
#' @param aggregation `"mean"` or `"median"`.
#' @return One number. Pairs without a value are left out; `NA` when no pair
#'   has one.
#' @noRd
summarise_pair_values <- function(values, aggregation) {
  values <- values[!is.na(values)]
  if (length(values) == 0) {
    return(NA_real_)
  }
  # Fork: the mean is the summary of Fried (2017) and of this package. The
  # median is less moved by a few pairs of near-identical scales, such as
  # two versions of one instrument.
  if (aggregation == "median") {
    return(stats::median(values))
  }
  mean(values)
}


#' Smallest and largest value, NA instead of a warning when there is none
#'
#' @param values Numeric vector.
#' @return One number.
#' @noRd
min_or_na <- function(values) {
  values <- values[!is.na(values)]
  if (length(values) == 0) NA_real_ else min(values)
}

max_or_na <- function(values) {
  values <- values[!is.na(values)]
  if (length(values) == 0) NA_real_ else max(values)
}


#' Check the share of specifications in the interval
#'
#' @param interval A number.
#' @return Nothing; stops with a message when the value is not usable.
#' @noRd
check_interval <- function(interval) {
  if (!is.numeric(interval) || length(interval) != 1 || is.na(interval) ||
      interval <= 0 || interval >= 1) {
    stop("`interval` must be one number above 0 and below 1, such as 0.9.", call. = FALSE)
  }
  invisible(NULL)
}


#' Check the choices to summarise separately
#'
#' @param by `NULL` or names of choices.
#' @return `by` without duplicates and without `"metric"`, which is always
#'   kept apart.
#' @noRd
check_by <- function(by) {
  if (is.null(by)) {
    return(character(0))
  }
  valid <- setdiff(names(multiverse_dimensions), "metric")
  if (!is.character(by) || !all(by %in% c(valid, "metric"))) {
    stop(
      "`by` must name choices of the multiverse: ",
      paste(valid, collapse = ", "), ".",
      call. = FALSE
    )
  }
  setdiff(unique(by), "metric")
}


#' Median and interval of the overlap over specifications
#'
#' @param values The overlap of each specification, without `NA`.
#' @param interval Share of specifications in the middle of the interval.
#' @return A list with `median`, `lower` and `upper`; `NA` when there are
#'   no values.
#' @noRd
compute_ensemble <- function(values, interval) {
  if (length(values) == 0) {
    return(list(median = NA_real_, lower = NA_real_, upper = NA_real_))
  }
  # Fork: quantiles of type 7, the default of R, which interpolate between
  # specifications. With few specifications the ends of the interval are
  # therefore not values of any one specification; type 1 would pick
  # observed values instead.
  tail_share <- (1 - interval) / 2
  bounds <- stats::quantile(values, probs = c(tail_share, 1 - tail_share), names = FALSE)
  list(
    median = stats::median(values),
    lower = bounds[1],
    upper = bounds[2]
  )
}


#' Where a value falls among other values
#'
#' @param value One number.
#' @param values The values to compare with, without `NA`.
#' @return Share of `values` below `value`, values equal to it counted
#'   half (a mid-rank percentile); `NA` when `value` is `NA` or there are no
#'   values.
#' @noRd
compute_percentile_of <- function(value, values) {
  if (is.na(value) || length(values) == 0) {
    return(NA_real_)
  }
  (sum(values < value) + 0.5 * sum(values == value)) / length(values)
}


#' Write a choice of a specification in words
#'
#' @param dimension The name of the choice, one of names(multiverse_dimensions).
#' @param value Its value.
#' @return A string.
#' @noRd
describe_choice <- function(dimension, value) {
  if (dimension == "direct_only") {
    return(if (isTRUE(value)) "direct only" else "direct and indirect")
  }
  if (dimension == "metric") {
    return(unname(overlap_metric_labels[as.character(value)]))
  }
  as.character(value)
}
