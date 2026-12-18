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
  scales <- levels(codings$domain$first$scale)
  multiverse <- multiverse_overlap(
    codings = codings,
    scale_sets = list(all = scales, first_four = scales[1:4]),
    metrics = c("jaccard", "dice", "chance_z"),
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )

  # 3 codings x 2 scale sets x 2 coverage rules x 3 metrics x 2 summaries.
  expect_equal(nrow(multiverse$specifications), 3 * 2 * 2 * 3 * 2)
  expect_equal(multiverse$specifications$specification_id, seq_len(72))
  expect_equal(nrow(unique(multiverse$specifications[, names(multiverse_dimensions)])), 72)
  # Only the codings given: no theme coding by the second coder.
  theme_rows <- multiverse$specifications$granularity == "theme"
  expect_true(all(multiverse$specifications$coder[theme_rows] == "first"))
  # Pairs: 28 per specification with all eight scales, 6 with four.
  n_pairs <- ifelse(multiverse$specifications$scale_set == "all", 28, 6)
  expect_equal(multiverse$specifications$n_pairs, n_pairs)
  expect_equal(nrow(multiverse$pairs), sum(n_pairs))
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
  scales <- levels(codings$domain$first$scale)
  scale_sets <- list(all = scales, without_phq9 = setdiff(scales, "PHQ-9"))
  multiverse <- multiverse_overlap(
    codings = codings,
    scale_sets = scale_sets,
    metrics = c("jaccard", "overlap_coefficient", "weighted_jaccard", "chance_z"),
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )
  specifications <- multiverse$specifications

  # Recompute every specification from its own row, with overlap_pairs().
  for (row in seq_len(nrow(specifications))) {
    choices <- specifications[row, ]
    bank <- codings[[as.character(choices$granularity)]][[as.character(choices$coder)]]
    bank <- bank[bank$scale %in% scale_sets[[as.character(choices$scale_set)]], ]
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
  expect_equal(as.character(multiverse$specifications$scale_set), c("all", "all"))
})

test_that("wrong inputs stop with a message that says what is wrong", {
  bank <- example_item_bank("depression")

  expect_error(multiverse_overlap(list(bank)), "named list of named lists")
  expect_error(multiverse_overlap(list(domain = bank)), "named list of named lists")
  expect_error(
    multiverse_overlap(bank, scale_sets = list(one = "PHQ-9")),
    "needs at least two scales"
  )
  expect_error(
    multiverse_overlap(bank, scale_sets = list(two = c("PHQ-9", "GDS"))),
    "not in the bank of granularity `as coded`, coder `as coded`: GDS"
  )
  expect_error(multiverse_overlap(bank, metrics = "cosine"), "Unknown metric")
  expect_error(multiverse_overlap(bank, aggregation = "mode"), "`aggregation`")
  expect_error(multiverse_overlap(bank, direct_only = NA), "`direct_only`")
  expect_error(summarise_sensitivity(list()), "result of multiverse_overlap")
})

test_that("summarise_sensitivity() keeps the main specification and one change at a time", {
  codings <- make_toy_codings()
  scales <- levels(codings$domain$first$scale)
  multiverse <- multiverse_overlap(
    codings = codings,
    scale_sets = list(all = scales, without_phq9 = setdiff(scales, "PHQ-9")),
    metrics = c("jaccard", "dice"),
    direct_only = c(FALSE, TRUE),
    aggregation = c("mean", "median")
  )
  sensitivity <- summarise_sensitivity(multiverse)

  # Main + granularity (theme) + coder (second) + scales + coverage + metric
  # + summary: one change each.
  expect_equal(nrow(sensitivity), 7)
  expect_equal(sensitivity$changed[1], "Main specification")
  expect_equal(
    sensitivity$changed[-1],
    c("Granularity", "Coder", "Scales", "Coverage", "Metric", "Summary over pairs")
  )
  expect_equal(
    sensitivity$changed_to[-1],
    c("theme", "second", "without_phq9", "direct only", "Dice coefficient", "median")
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


test_that("summarise_pair_stability() ranks the pairs of one set of scales only", {
  bank <- example_item_bank("depression")
  scales <- levels(bank$scale)
  multiverse <- multiverse_overlap(
    bank,
    scale_sets = list(all = scales, first_four = scales[1:4]),
    metrics = c("jaccard", "weighted_jaccard")
  )

  main_set <- summarise_pair_stability(multiverse)
  expect_equal(nrow(main_set), 28)
  expect_true(all(main_set$n_specifications == 2))

  small_set <- summarise_pair_stability(multiverse, scale_set = "first_four")
  expect_equal(nrow(small_set), 6)

  expect_error(summarise_pair_stability(multiverse, scale_set = "none"), "one of the sets")
  expect_error(summarise_pair_stability(multiverse, share = 0.6), "`share`")
})
