# The comparison of coded overlap and wording is tested on made-up pairs of
# scales where the right answer is known by hand, and on simulated pairs with
# a known truth. The figure is tested by reading what it draws from its
# layers.

# Six pairs of four scales. With the cut points below, exactly one pair is
# coded alike and worded differently (A and B), exactly one is coded apart
# and worded alike (A and C), and one sits exactly on two cut points (C and D).
make_overlap_wording_pairs <- function() {
  data.frame(
    scale_a = c("A", "A", "B", "A", "B", "C"),
    scale_b = c("B", "C", "C", "D", "D", "D"),
    jaccard = c(0.6, 0.1, 0.6, 0.1, 0.3, 0.5),
    cosine_of_means = c(0.3, 0.8, 0.8, 0.3, 0.5, 0.4),
    stringsAsFactors = FALSE
  )
}
toy_overlap_cuts <- c(lower = 0.2, upper = 0.5)
toy_wording_cuts <- c(lower = 0.4, upper = 0.7)

# All text a plot writes, over all layers, with the place and the colour of
# every line.
find_text_of_overlap_plot <- function(plot) {
  text_table <- data.frame(label = character(0), x = numeric(0), y = numeric(0), colour = character(0))
  for (layer in seq_along(plot$layers)) {
    layer_table <- ggplot2::layer_data(plot, layer)
    if ("label" %in% names(layer_table)) {
      text_table <- rbind(text_table, layer_table[c("label", "x", "y", "colour")])
    }
  }
  text_table
}
list_text_of_overlap_plot <- function(plot) {
  as.character(find_text_of_overlap_plot(plot)$label)
}

# All points a plot draws. The points of the pairs lie inside the panel; the
# two keys of the lists lie to the right of it, past the end of the overlap
# axis.
find_points <- function(plot) {
  point_table <- data.frame(x = numeric(0), y = numeric(0), colour = character(0), shape = numeric(0))
  for (layer in seq_along(plot$layers)) {
    if (inherits(plot$layers[[layer]]$geom, "GeomPoint")) {
      layer_table <- ggplot2::layer_data(plot, layer)
      point_table <- rbind(point_table, layer_table[c("x", "y", "colour", "shape")])
    }
  }
  panel_right <- plot$coordinates$limits$x[2]
  point_table$is_key <- point_table$x > panel_right
  point_table
}
# The number of pairs a plot draws in one colour.
count_points <- function(plot, colour) {
  point_table <- find_points(plot)
  sum(point_table$colour == colour & !point_table$is_key)
}
find_key_points <- function(plot) {
  point_table <- find_points(plot)
  point_table[point_table$is_key, ]
}

# The two shaded corners of a plot, in the order in which they are drawn:
# first "coded apart, worded alike", then "coded alike, worded differently".
find_shaded_corners <- function(plot) {
  is_rectangle <- vapply(plot$layers, function(layer) inherits(layer$geom, "GeomRect"), logical(1))
  lapply(which(is_rectangle), function(layer) ggplot2::layer_data(plot, layer))
}


# ---- the flags ---------------------------------------------------------------

test_that("pairs are flagged in the two corners and nowhere else", {
  pairs <- make_overlap_wording_pairs()
  flagged <- flag_coding_wording_disagreement(pairs, toy_overlap_cuts, toy_wording_cuts)
  expect_equal(
    as.character(flagged$disagreement),
    c(
      "Coded alike, worded differently", "Coded apart, worded alike", "Neither",
      "Neither", "Neither",
      # C and D sit exactly on the upper cut of the overlap and on the lower
      # cut of the wording, and a pair on a cut point counts as beyond it.
      "Coded alike, worded differently"
    )
  )
  expect_equal(
    levels(flagged$disagreement),
    c("Coded alike, worded differently", "Coded apart, worded alike", "Neither")
  )
  # The other columns are untouched.
  expect_equal(flagged[names(pairs)], pairs)
})

test_that("without cut points the thirds of the pairs are used", {
  # Nine pairs on a three by three grid: one pair for every combination of a
  # low, a middle and a high value on both measures. The thirds then cut at
  # 0.3 and 0.5, and each corner holds exactly one pair.
  grid <- expand.grid(jaccard = c(0.1, 0.4, 0.7), cosine_of_means = c(0.1, 0.4, 0.7))
  expect_equal(find_tertile_cuts(grid$jaccard), c(lower = 0.3, upper = 0.5))

  flagged <- flag_coding_wording_disagreement(grid)
  is_alike_differently <- grid$jaccard == 0.7 & grid$cosine_of_means == 0.1
  is_apart_alike <- grid$jaccard == 0.1 & grid$cosine_of_means == 0.7
  expect_equal(flagged$disagreement == "Coded alike, worded differently", is_alike_differently)
  expect_equal(flagged$disagreement == "Coded apart, worded alike", is_apart_alike)

  # Cut points for one measure only: the other one is still cut at thirds.
  only_overlap_given <- flag_coding_wording_disagreement(grid, overlap_cuts = c(lower = 0.3, upper = 0.5))
  expect_equal(only_overlap_given$disagreement, flagged$disagreement)
})

test_that("another summary of the wording can be used", {
  pairs <- make_overlap_wording_pairs()
  renamed <- data.frame(overlap = pairs$jaccard, mean_best_match = pairs$cosine_of_means)
  flagged <- flag_coding_wording_disagreement(
    renamed, toy_overlap_cuts, toy_wording_cuts,
    overlap_column = "overlap", wording_column = "mean_best_match"
  )
  expect_equal(sum(flagged$disagreement == "Coded apart, worded alike"), 1)
  expect_equal(sum(flagged$disagreement == "Coded alike, worded differently"), 2)
})

test_that("the table of scale pairs of check_embedding() can be flagged and drawn as it is", {
  # Four scales, each with its own two domains plus a chain of shared ones,
  # so that the Jaccard index differs between pairs of scales.
  raw <- data.frame(
    item_id = paste0("item_", 1:12),
    scale = rep(c("A", "B", "C", "D"), each = 3),
    domain = c(
      "one", "two", "three",
      "one", "two", "four",
      "one", "five", "six",
      "seven", "eight", "nine"
    ),
    stringsAsFactors = FALSE
  )
  set.seed(11)
  embeddings <- matrix(stats::rnorm(12 * 5), nrow = 12, dimnames = list(raw$item_id, NULL))
  check <- check_embedding(as_item_bank(raw), embeddings)

  # A-B share two of four domains, A-C and B-C one of five, D shares nothing.
  expect_equal(check$scale_pairs$jaccard, c(2 / 4, 1 / 5, 0, 1 / 5, 0, 0))

  # The thirds of the overlap are 0 and 0.2: the three pairs with D are low,
  # the three others high. Which of them are worded alike depends on the
  # made-up vectors, so only the pairs that cannot be flagged are tested.
  flagged <- flag_coding_wording_disagreement(check$scale_pairs)
  expect_equal(nrow(flagged), 6)
  involves_d <- flagged$scale_b == "D"
  expect_false(any(flagged$disagreement[involves_d] == "Coded alike, worded differently"))
  expect_false(any(flagged$disagreement[!involves_d] == "Coded apart, worded alike"))
  expect_s3_class(plot_overlap_against_wording(check$scale_pairs), "ggplot")
})

test_that("thirds that cannot split the pairs are refused", {
  # Five of six pairs share nothing, so both thirds of the overlap are 0.
  mostly_no_overlap <- data.frame(
    jaccard = c(0, 0, 0, 0, 0, 0.5),
    cosine_of_means = c(0.1, 0.2, 0.3, 0.4, 0.5, 0.6)
  )
  expect_error(flag_coding_wording_disagreement(mostly_no_overlap), "set the cuts by hand")
  # With cut points for the overlap the pairs can be flagged.
  flagged <- flag_coding_wording_disagreement(mostly_no_overlap, overlap_cuts = c(lower = 0, upper = 0.5))
  expect_equal(as.character(flagged$disagreement[5]), "Coded apart, worded alike")
})

test_that("input that cannot be flagged gives a clear error", {
  pairs <- make_overlap_wording_pairs()
  expect_error(
    flag_coding_wording_disagreement(as.matrix(pairs[c("jaccard", "cosine_of_means")])),
    "must be a data frame"
  )
  expect_error(
    flag_coding_wording_disagreement(pairs[c("scale_a", "scale_b", "jaccard")], toy_overlap_cuts, toy_wording_cuts),
    "not found in `pairs`: `cosine_of_means`"
  )
  expect_error(
    flag_coding_wording_disagreement(pairs, c(lower = 0.5, upper = 0.5), toy_wording_cuts),
    "lower cut has to be smaller"
  )
  expect_error(
    flag_coding_wording_disagreement(pairs, c(0.2, 0.5), toy_wording_cuts),
    "named `lower` and `upper`"
  )
  with_gap <- pairs
  with_gap$cosine_of_means[2] <- NA
  expect_error(
    flag_coding_wording_disagreement(with_gap, toy_overlap_cuts, toy_wording_cuts),
    "no overlap or no wording similarity"
  )
})


# ---- simulation with a known truth -------------------------------------------

# With thirds as cut points, a ninth of the pairs falls into each corner when
# the two measures have nothing to do with each other, and none when the
# wording follows the coded overlap closely.
simulate_overlap_wording_pairs <- function(n_pairs, noise_sd, seed) {
  set.seed(seed)
  overlap <- stats::runif(n_pairs)
  if (is.infinite(noise_sd)) {
    wording <- stats::runif(n_pairs)
  } else {
    wording <- overlap + stats::rnorm(n_pairs, sd = noise_sd)
  }
  data.frame(jaccard = overlap, cosine_of_means = wording)
}

test_that("unrelated measures put a ninth of the pairs into each corner", {
  unrelated <- simulate_overlap_wording_pairs(n_pairs = 9000, noise_sd = Inf, seed = 1)
  flagged <- flag_coding_wording_disagreement(unrelated)
  expect_equal(mean(flagged$disagreement == "Coded alike, worded differently"), 1 / 9, tolerance = 0.1)
  expect_equal(mean(flagged$disagreement == "Coded apart, worded alike"), 1 / 9, tolerance = 0.1)
})

test_that("measures that agree put no pair into a corner", {
  agreeing <- simulate_overlap_wording_pairs(n_pairs = 9000, noise_sd = 0.02, seed = 2)
  flagged <- flag_coding_wording_disagreement(agreeing)
  expect_equal(sum(flagged$disagreement != "Neither"), 0)
})


# ---- the figure --------------------------------------------------------------

test_that("limits are widened to round numbers and round numbers stay", {
  expect_equal(round_limits_outward(c(0.03, 0.727)), c(0, 0.8))
  expect_equal(round_limits_outward(c(0.359, 0.93)), c(0.3, 1))
  expect_equal(round_limits_outward(c(0.2, 0.8)), c(0.2, 0.8))
  expect_equal(round_limits_outward(c(0.21, 0.79), step = 0.2), c(0.2, 0.8))
})

test_that("the figure draws every pair once and names the pairs of the two corners", {
  plot <- plot_overlap_against_wording(make_overlap_wording_pairs(), toy_overlap_cuts, toy_wording_cuts)
  expect_s3_class(plot, "ggplot")
  expect_equal(count_points(plot, "#00204D"), 2)
  expect_equal(count_points(plot, "#8C7F3F"), 1)
  expect_equal(count_points(plot, "#9A9A9A"), 3)

  text <- list_text_of_overlap_plot(plot)
  expect_true(all(c("2 of 6 pairs", "1 of 6 pairs") %in% text))
  expect_true(all(c("A \u2013 B", "C \u2013 D", "A \u2013 C") %in% text))
  expect_false(any(c("B \u2013 C", "A \u2013 D", "B \u2013 D") %in% text))
  # The lower list starts with the least similar wording: A and B (0.3)
  # before C and D (0.4).
  expect_lt(match("A \u2013 B", text), match("C \u2013 D", text))
})

test_that("no text is drawn in a series colour and each heading has a key like the points of its pairs", {
  plot <- plot_overlap_against_wording(make_overlap_wording_pairs(), toy_overlap_cuts, toy_wording_cuts)
  text_table <- find_text_of_overlap_plot(plot)
  # Text is black or the quiet grey, never the colour of a kind of pair.
  expect_setequal(unique(text_table$colour), c("black", "#5F5F5F"))

  keys <- find_key_points(plot)
  expect_equal(nrow(keys), 2)
  # A triangle for the pairs coded apart and worded alike, a circle for the
  # pairs coded alike and worded differently, as inside the panel.
  apart_alike_key <- keys[keys$colour == "#8C7F3F", ]
  alike_differently_key <- keys[keys$colour == "#00204D", ]
  expect_equal(apart_alike_key$shape, 17)
  expect_equal(alike_differently_key$shape, 19)
  pairs_in_panel <- find_points(plot)
  pairs_in_panel <- pairs_in_panel[!pairs_in_panel$is_key, ]
  expect_equal(unique(pairs_in_panel$shape[pairs_in_panel$colour == "#8C7F3F"]), 17)
  expect_equal(unique(pairs_in_panel$shape[pairs_in_panel$colour == "#00204D"]), 19)
  # Each key is level with its heading, and the heading starts after it.
  upper_heading <- text_table[text_table$label == "Coded apart, worded alike", ]
  lower_heading <- text_table[text_table$label == "Coded alike, worded differently", ]
  expect_equal(apart_alike_key$y, upper_heading$y)
  expect_equal(alike_differently_key$y, lower_heading$y)
  expect_gt(upper_heading$x, apart_alike_key$x)
  expect_gt(lower_heading$x, alike_differently_key$x)
  # The other lines of a list start further left than the heading, where the
  # key stands.
  expect_lt(text_table$x[text_table$label == "A \u2013 C"], apart_alike_key$x)
})

test_that("the shaded corners end at the cut points that mark the pairs", {
  plot <- plot_overlap_against_wording(make_overlap_wording_pairs(), toy_overlap_cuts, toy_wording_cuts)
  corners <- find_shaded_corners(plot)
  expect_length(corners, 2)
  # Coded apart, worded alike: left of the lower overlap cut, above the upper
  # wording cut.
  expect_equal(corners[[1]]$xmax, 0.2)
  expect_equal(corners[[1]]$ymin, 0.7)
  # Coded alike, worded differently: right of the upper overlap cut, below
  # the lower wording cut.
  expect_equal(corners[[2]]$xmin, 0.5)
  expect_equal(corners[[2]]$ymax, 0.4)

  # Without cut points the corners end at the thirds (0.3 and 0.5 on the
  # three by three grid), and the one pair of each corner is coloured.
  grid <- expand.grid(jaccard = c(0.1, 0.4, 0.7), cosine_of_means = c(0.1, 0.4, 0.7))
  grid$scale_a <- paste0("S", 1:9)
  grid$scale_b <- paste0("T", 1:9)
  plot_with_thirds <- plot_overlap_against_wording(grid)
  corners <- find_shaded_corners(plot_with_thirds)
  expect_equal(corners[[1]]$xmax, 0.3)
  expect_equal(corners[[1]]$ymin, 0.5)
  expect_equal(count_points(plot_with_thirds, "#00204D"), 1)
  expect_equal(count_points(plot_with_thirds, "#8C7F3F"), 1)
})

test_that("names of the pairs can be given", {
  pairs <- make_overlap_wording_pairs()
  plot <- plot_overlap_against_wording(
    pairs, toy_overlap_cuts, toy_wording_cuts,
    pair_names = paste("Pair", 1:6)
  )
  text <- list_text_of_overlap_plot(plot)
  expect_true(all(c("Pair 1", "Pair 2", "Pair 6") %in% text))
  expect_false("A \u2013 B" %in% text)
})

test_that("a list names at most n_names pairs and counts the rest", {
  many_pairs <- data.frame(
    scale_a = paste0("S", 1:8), scale_b = paste0("T", 1:8),
    jaccard = c(rep(0.6, 5), 0.1, 0.3, 0.3),
    cosine_of_means = c(0.30, 0.31, 0.32, 0.33, 0.34, 0.8, 0.5, 0.6)
  )
  plot <- plot_overlap_against_wording(many_pairs, toy_overlap_cuts, toy_wording_cuts, n_names = 3)
  text <- list_text_of_overlap_plot(plot)
  expect_true(all(c("5 of 8 pairs", "and 2 more", "S1 \u2013 T1", "S3 \u2013 T3") %in% text))
  expect_false("S4 \u2013 T4" %in% text)
  # All five are still drawn as points.
  expect_equal(count_points(plot, "#00204D"), 5)
})

test_that("a corner without pairs is drawn as an empty list", {
  no_disagreement <- make_overlap_wording_pairs()[c(3, 4, 5), ]
  plot <- plot_overlap_against_wording(no_disagreement, toy_overlap_cuts, toy_wording_cuts)
  text <- list_text_of_overlap_plot(plot)
  expect_equal(sum(text == "0 of 3 pairs"), 2)
  expect_equal(count_points(plot, "#9A9A9A"), 3)
  expect_equal(count_points(plot, "#00204D"), 0)
  # The empty lists keep their keys, so that the two lists look alike.
  expect_equal(nrow(find_key_points(plot)), 2)
})

test_that("the figure stops or warns when it cannot be drawn well", {
  pairs <- make_overlap_wording_pairs()
  expect_error(
    plot_overlap_against_wording(pairs, toy_overlap_cuts, toy_wording_cuts, pair_names = c("one", "two")),
    "one name for every row"
  )
  with_gap <- pairs
  with_gap$cosine_of_means[2] <- NA
  expect_error(
    plot_overlap_against_wording(with_gap, toy_overlap_cuts, toy_wording_cuts),
    "no overlap or no wording similarity"
  )
  # Two long lists at a large line height run into each other.
  crowded <- data.frame(
    scale_a = paste0("S", 1:20), scale_b = paste0("T", 1:20),
    jaccard = rep(c(0.6, 0.1), each = 10),
    cosine_of_means = rep(c(0.3, 0.8), each = 10)
  )
  expect_warning(
    plot_overlap_against_wording(crowded, toy_overlap_cuts, toy_wording_cuts, line_height = 0.08),
    "run into each other"
  )
})
