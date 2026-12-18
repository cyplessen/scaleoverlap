# Tests of the multiverse: the grid has the expected size, every
# specification can be traced to its choices, and specifications reproduce
# values computed directly with overlap_pairs() and summarise_overlap().

# Two granularities; the domain level has two coders, the theme level one.
# The "second" coder moves all items on Fatigue to Energy loss.
make_toy_codings <- function() {
  bank <- example_item_bank("depression")
  second_coder <- bank
  second_coder$domain[second_coder$domain == "Fatigue"] <- "Energy loss"
  theme_bank <- bank
  theme_bank$domain <- ifelse(
    theme_bank$domain %in% c("Fatigue", "Energy loss", "Early insomnia", "Hypersomnia"),
    "Body",
    theme_bank$domain
  )
  list(
    domain = list(first = bank, second = second_coder),
    theme = list(first = theme_bank)
  )
}

test_that("the grid has one row per combination of the choices given", {
  codings <- make_toy_codings()
  multiverse <- multiverse_overlap(
    codings = codings,
    metrics = c("jaccard", "dice", "chance_z"),
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )

  # 3 codings x 2 coverage rules x 3 metrics x 2 summaries.
  expect_equal(nrow(multiverse$specifications), 3 * 2 * 3 * 2)
  expect_equal(multiverse$specifications$specification_id, seq_len(36))
  expect_equal(nrow(unique(multiverse$specifications[, names(multiverse_dimensions)])), 36)
  # The set of scales is not a choice of the multiverse.
  expect_false("scale_set" %in% names(multiverse$specifications))
  # Only the codings given: no theme coding by the second coder.
  theme_rows <- multiverse$specifications$granularity == "theme"
  expect_true(all(multiverse$specifications$coder[theme_rows] == "first"))
  # One set of scales: 28 pairs of eight scales in every specification.
  expect_true(all(multiverse$specifications$n_scales == 8))
  expect_true(all(multiverse$specifications$n_pairs == 28))
  expect_equal(nrow(multiverse$pairs), 36 * 28)
  expect_equal(multiverse$scales, levels(codings$domain$first$scale))
})

test_that("one multiverse compares one set of scales, the same in every coding", {
  codings <- make_toy_codings()
  self_report <- c("PHQ-9", "BDI", "CES-D", "SDS")
  multiverse <- multiverse_overlap(codings, scales = self_report, metrics = c("jaccard", "dice"))

  expect_equal(multiverse$scales, self_report)
  expect_true(all(multiverse$specifications$n_pairs == 6))
  # Every specification holds the same six pairs.
  pairs_of_specification <- split(
    paste(multiverse$pairs$scale_a, multiverse$pairs$scale_b),
    multiverse$pairs$specification_id
  )
  expect_true(all(vapply(pairs_of_specification, identical, logical(1), pairs_of_specification[[1]])))
  # The main specification is the overlap of these four scales alone.
  only_self_report <- codings$domain$first[codings$domain$first$scale %in% self_report, ]
  expect_equal(
    multiverse$specifications$overlap[1],
    summarise_overlap(only_self_report)$mean_jaccard
  )
  # The order of the bank, whatever the order given.
  reordered <- multiverse_overlap(codings, scales = rev(self_report))
  expect_equal(reordered$scales, self_report)

  # Without a set: the scales of the first bank. A later bank without one of
  # them stops, because it would answer another question.
  short_bank <- codings$domain$second
  short_bank <- short_bank[short_bank$scale != "SDS", ]
  expect_error(
    multiverse_overlap(list(domain = list(first = codings$domain$first, second = short_bank))),
    "Scales missing from the bank of granularity `domain`, coder `second`: SDS"
  )
  # A bank with a scale more is fine: the extra scale is left out.
  expect_equal(
    multiverse_overlap(list(domain = list(
      first = short_bank, second = codings$domain$first
    )))$specifications$n_scales,
    c(7, 7)
  )
})

test_that("the main specification is row 1 and reproduces summarise_overlap()", {
  codings <- make_toy_codings()
  multiverse <- multiverse_overlap(
    codings = codings,
    metrics = c("jaccard", "dice"),
    direct_only = c(FALSE, TRUE)
  )
  main <- multiverse$specifications[1, ]

  expect_equal(as.character(main$granularity), "domain")
  expect_equal(as.character(main$coder), "first")
  expect_equal(as.character(main$metric), "jaccard")
  expect_false(main$direct_only)
  expect_equal(main$overlap, summarise_overlap(codings$domain$first)$mean_jaccard)
})

test_that("every specification can be traced to its choices", {
  codings <- make_toy_codings()
  without_phq9 <- setdiff(levels(codings$domain$first$scale), "PHQ-9")
  multiverse <- multiverse_overlap(
    codings = codings,
    scales = without_phq9,
    metrics = c("jaccard", "overlap_coefficient", "weighted_jaccard", "chance_z"),
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )
  specifications <- multiverse$specifications

  # Recompute every specification from its own row, with overlap_pairs().
  for (row in seq_len(nrow(specifications))) {
    choices <- specifications[row, ]
    bank <- codings[[as.character(choices$granularity)]][[as.character(choices$coder)]]
    bank <- bank[bank$scale %in% without_phq9, ]
    metric <- as.character(choices$metric)
    values <- overlap_pairs(bank, metric = metric, direct_only = choices$direct_only)[[metric]]
    summary_function <- if (choices$aggregation == "mean") mean else stats::median

    expect_equal(choices$overlap, summary_function(values, na.rm = TRUE))
    expect_equal(
      multiverse$pairs$overlap[multiverse$pairs$specification_id == choices$specification_id],
      values
    )
  }
})

test_that("one item bank is accepted as one coding", {
  bank <- example_item_bank("depression")
  multiverse <- multiverse_overlap(bank, metrics = c("jaccard", "weighted_jaccard"))

  expect_equal(nrow(multiverse$specifications), 2)
  expect_equal(as.character(multiverse$specifications$granularity), c("as coded", "as coded"))
  expect_equal(multiverse$specifications$n_scales, c(8, 8))
})

test_that("wrong inputs stop with a message that says what is wrong", {
  bank <- example_item_bank("depression")

  expect_error(multiverse_overlap(list(bank)), "named list of named lists")
  expect_error(multiverse_overlap(list(domain = bank)), "named list of named lists")
  expect_error(multiverse_overlap(bank, scales = "PHQ-9"), "at least two scales")
  expect_error(
    multiverse_overlap(bank, scales = c("PHQ-9", "GDS")),
    "missing from the bank of granularity `as coded`, coder `as coded`: GDS"
  )
  # Several sets in one call are refused: each set is its own question.
  expect_error(
    multiverse_overlap(bank, scales = list(all = levels(bank$scale))),
    "once per set"
  )
  expect_error(multiverse_overlap(bank, metrics = "cosine"), "Unknown metric")
  expect_error(multiverse_overlap(bank, aggregation = "mode"), "`aggregation`")
  expect_error(multiverse_overlap(bank, direct_only = NA), "`direct_only`")
  expect_error(summarise_sensitivity(list()), "result of multiverse_overlap")
})

test_that("summarise_sensitivity() keeps the main specification and one change at a time", {
  codings <- make_toy_codings()
  multiverse <- multiverse_overlap(
    codings = codings,
    metrics = c("jaccard", "dice"),
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )
  sensitivity <- summarise_sensitivity(multiverse)

  # Main + granularity (theme) + coder (second) + coverage + metric +
  # summary: one change each.
  expect_equal(nrow(sensitivity), 6)
  expect_equal(sensitivity$changed[1], "Main specification")
  expect_equal(
    sensitivity$changed[-1],
    c("Granularity", "Coder", "Coverage", "Metric", "Summary over pairs")
  )
  expect_equal(
    sensitivity$changed_to[-1],
    c("theme", "second", "direct only", "Dice coefficient", "median")
  )
  # Each changed row differs from the main row in that choice only.
  coverage_row <- sensitivity[sensitivity$changed == "Coverage", ]
  expect_equal(
    coverage_row$overlap,
    summarise_overlap(codings$domain$first, direct_only = TRUE)$mean_jaccard
  )
})

test_that("summarise_pair_stability() finds a pair that is always on top", {
  # A and B are near copies; C and D share little with anything. Under every
  # specification A-B is the highest pair.
  raw <- data.frame(
    item_id = c(paste0("a", 1:4), paste0("b", 1:4), paste0("c", 1:3), paste0("d", 1:3)),
    scale = rep(c("A", "B", "C", "D"), times = c(4, 4, 3, 3)),
    domain = c(
      "sad", "sleep", "guilt", "fatigue",
      "sad", "sleep", "guilt", "appetite",
      "sad", "anger", "worry",
      "fatigue", "pain", "panic"
    ),
    stringsAsFactors = FALSE
  )
  multiverse <- multiverse_overlap(
    as_item_bank(raw),
    metrics = c("jaccard", "overlap_coefficient", "weighted_jaccard", "chance_z")
  )
  stability <- summarise_pair_stability(multiverse, share = 0.1)

  expect_equal(nrow(stability), 6)
  expect_equal(c(stability$scale_a[1], stability$scale_b[1]), c("A", "B"))
  expect_equal(stability$share_top[1], 1)
  expect_equal(stability$median_percentile[1], 1)
  expect_equal(stability$n_specifications[1], 4)
})

test_that("summarise_pair_stability() treats a pair the same whichever scale comes first", {
  bank <- example_item_bank("depression")
  reordered <- bank
  reordered$scale <- factor(reordered$scale, levels = rev(levels(reordered$scale)))
  multiverse <- multiverse_overlap(list(domain = list(first = bank, reordered = reordered)))
  stability <- summarise_pair_stability(multiverse)

  expect_equal(nrow(stability), 28)
  expect_true(all(stability$n_specifications == 2))
  expect_true(all(stability$scale_a < stability$scale_b))
})

test_that("plot_specification_curve() draws one metric and marks the main specification", {
  bank <- example_item_bank("depression")
  multiverse <- multiverse_overlap(
    bank,
    metrics = c("jaccard", "chance_z"),
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )

  expect_message(plot <- plot_specification_curve(multiverse), "different scales")
  expect_s3_class(plot, "ggplot")
  expect_no_error(ggplot2::ggplot_build(plot))
  # Four specifications of the Jaccard index; the rows below name the two
  # choices that vary (coverage and summary), two values each.
  built <- ggplot2::ggplot_build(plot)
  axis_labels <- built$layout$panel_params[[1]]$y$get_labels()
  expect_true(all(c(
    "Coverage: direct and indirect", "Coverage: direct only",
    "Summary over pairs: mean", "Summary over pairs: median"
  ) %in% axis_labels))
  expect_false(any(grepl("^Metric", axis_labels)))

  z_plot <- plot_specification_curve(multiverse, metric = "chance_z", threshold = 2)
  expect_s3_class(z_plot, "ggplot")
  expect_match(z_plot$labels$subtitle, "chance-corrected z")
  expect_error(plot_specification_curve(multiverse, metric = "dice"), "one of the metrics")
})


test_that("summarise_pair_stability() checks its share", {
  multiverse <- multiverse_overlap(example_item_bank("depression"))
  expect_error(summarise_pair_stability(multiverse, share = 0.6), "`share`")
})

test_that("summarise_multiverse() gives the median and interval of every metric", {
  codings <- make_toy_codings()
  metrics <- c("jaccard", "dice", "overlap_coefficient", "weighted_jaccard", "chance_z")
  multiverse <- multiverse_overlap(
    codings = codings,
    metrics = metrics,
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )
  ensemble <- summarise_multiverse(multiverse)
  specifications <- multiverse$specifications

  expect_equal(as.character(ensemble$metric), metrics)
  # 3 codings x 2 coverage rules x 2 summaries per metric.
  expect_true(all(ensemble$n_specifications == 12))
  for (metric in metrics) {
    values <- specifications$overlap[specifications$metric == metric]
    row <- ensemble[ensemble$metric == metric, ]
    expect_equal(row$median, stats::median(values))
    expect_equal(row$lower, unname(stats::quantile(values, 0.05)))
    expect_equal(row$upper, unname(stats::quantile(values, 0.95)))
    expect_equal(row$min, min(values))
    expect_equal(row$max, max(values))
    # The main specification of a metric: every other choice at its first value.
    main_row <- specifications[specifications$metric == metric, ][1, ]
    expect_equal(row$main, main_row$overlap)
    expect_true(row$lower <= row$median && row$median <= row$upper)
  }
  expect_equal(ensemble$main[1], specifications$overlap[1])

  # A wider interval is never narrower.
  wide <- summarise_multiverse(multiverse, interval = 0.99)
  expect_true(all(wide$lower <= ensemble$lower & wide$upper >= ensemble$upper))

  expect_error(summarise_multiverse(multiverse, interval = 1), "`interval`")
  expect_error(summarise_multiverse(multiverse, by = "scale_set"), "`by`")
})

test_that("summarise_multiverse() places the main specification among the others", {
  # Five specifications with known values: the main one is the middle.
  toy <- list(
    specifications = data.frame(
      specification_id = 1:5,
      granularity = factor(rep("domain", 5)),
      coder = factor(rep("first", 5)),
      direct_only = FALSE,
      metric = factor(rep("jaccard", 5)),
      aggregation = factor(rep("mean", 5)),
      overlap = c(0.3, 0.1, 0.2, 0.4, 0.5)
    ),
    pairs = data.frame(specification_id = integer(0), overlap = numeric(0))
  )
  ensemble <- summarise_multiverse(toy, interval = 0.5)
  expect_equal(ensemble$main, 0.3)
  expect_equal(ensemble$median, 0.3)
  # quantile(type 7) of 0.1 ... 0.5 at 0.25 and 0.75.
  expect_equal(ensemble$lower, 0.2)
  expect_equal(ensemble$upper, 0.4)
  # Two values below, one equal (itself, counted half): 2.5 of 5.
  expect_equal(ensemble$main_percentile, 0.5)

  # A tie counts half.
  toy$specifications$overlap <- c(0.3, 0.3, 0.1, 0.1, 0.5)
  expect_equal(summarise_multiverse(toy)$main_percentile, (2 + 0.5 * 2) / 5)
})

test_that("summarise_multiverse() can keep choices apart", {
  codings <- make_toy_codings()
  multiverse <- multiverse_overlap(codings, metrics = c("jaccard", "chance_z"))
  by_granularity <- summarise_multiverse(multiverse, by = "granularity")

  expect_equal(nrow(by_granularity), 4)
  expect_equal(as.character(by_granularity$granularity), c("domain", "theme", "domain", "theme"))
  expect_equal(by_granularity$n_specifications, c(2, 1, 2, 1))
  # The main specification is in the domain rows only.
  expect_false(anyNA(by_granularity$main[by_granularity$granularity == "domain"]))
  expect_true(all(is.na(by_granularity$main[by_granularity$granularity == "theme"])))
  # The metric is always kept apart, asked for or not.
  expect_equal(summarise_multiverse(multiverse, by = c("metric", "granularity")), by_granularity)
})

test_that("plot_multiverse_summary() draws one panel per metric", {
  bank <- example_item_bank("depression")
  metrics <- c("jaccard", "dice", "overlap_coefficient", "weighted_jaccard", "chance_z")
  multiverse <- multiverse_overlap(
    bank,
    metrics = metrics,
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )
  plot <- plot_multiverse_summary(multiverse)

  expect_s3_class(plot, "ggplot")
  built <- ggplot2::ggplot_build(plot)
  expect_equal(nrow(built$layout$layout), 5)
  expect_equal(
    as.character(built$layout$layout$panel),
    c("Jaccard index", "Dice coefficient", "Overlap coefficient",
      "Item-weighted Jaccard index", "Chance-corrected z")
  )
  # One point per specification, in five panels of four.
  points <- built$data[[3]]
  main_points <- built$data[[4]]
  expect_equal(nrow(points) + nrow(main_points), 20)
  expect_equal(nrow(main_points), 5)
  expect_match(plot$labels$subtitle, "4 specifications")

  expect_error(plot_multiverse_summary(multiverse, interval = 2), "`interval`")
})

test_that("plot_specification_curve() can leave out the band", {
  multiverse <- multiverse_overlap(
    example_item_bank("depression"),
    direct_only = c(FALSE, TRUE)
  )
  with_band <- plot_specification_curve(multiverse)
  without_band <- plot_specification_curve(multiverse, interval = NULL)

  expect_match(with_band$labels$subtitle, "Median over specifications")
  expect_false(grepl("Median over specifications", without_band$labels$subtitle))
  expect_equal(length(with_band$layers), length(without_band$layers) + 2)
})

test_that("values that round to zero are written without a minus sign", {
  expect_equal(format_overlap(c(-0.0004, 0.123, NA), 1), c("0.0", "0.1", "NA"))
  # Two ticks at least, also on a narrow axis.
  expect_gte(length(scales_pretty_breaks(c(0.08, 0.73))), 2)
  expect_gte(length(scales_pretty_breaks(c(0.41, 0.46))), 2)
})
