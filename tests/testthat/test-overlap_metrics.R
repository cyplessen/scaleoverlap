# The five overlap metrics on the toy bank (see helper-toy_bank.R), with every
# expected value worked out by hand.
#
# Domain sets: A = {sad, sleep, fatigue}, B = {sad, sleep, appetite},
# C = {guilt}; five domains in the bank (N = 5).
#
#           shared  a  b   Jaccard  Dice   overlap coef.
#   A-B       2     3  3   2/4      4/6    2/3
#   A-C       0     3  1   0        0      0
#   B-C       0     3  1   0        0      0
#
# Chance-corrected z, hypergeometric with N = 5:
#   A-B: expected 3 * 3 / 5 = 1.8, variance 3*3*2*2 / (25 * 4) = 0.36,
#        z = (2 - 1.8) / 0.6 = 1/3
#   A-C, B-C: expected 3 * 1 / 5 = 0.6, variance 3*1*2*4 / (25 * 4) = 0.24,
#        z = -0.6 / sqrt(0.24)
#
# Item weights (share of the scale's items on each domain; b2 is a compound
# item on sleep and appetite and splits its weight):
#   A: sad 1/3, sleep 1/3, fatigue 1/3
#   B: sad 1/2, sleep 1/4, appetite 1/4
#   C: guilt 1
#   A-B: smaller shares 1/3 + 1/4 = 7/12, larger shares 1/2 + 1/3 + 1/3 + 1/4
#        = 17/12, item-weighted Jaccard 7/17
#
# With direct coverage only, B keeps sad (b1) and nothing else:
#   A-B: Jaccard 1/3, Dice 2/4, overlap coefficient 1/1,
#        item-weighted Jaccard (1/3) / (1 + 1/3 + 1/3) = 1/5,
#        z: expected 3/5, variance 3*1*2*4 / 100 = 0.24, z = 0.4 / sqrt(0.24)

test_that("each metric reproduces the values computed by hand", {
  bank <- make_toy_bank()

  expect_equal(overlap_pairs(bank, metric = "jaccard")$jaccard, c(1 / 2, 0, 0))
  expect_equal(overlap_pairs(bank, metric = "dice")$dice, c(2 / 3, 0, 0))
  expect_equal(
    overlap_pairs(bank, metric = "overlap_coefficient")$overlap_coefficient,
    c(2 / 3, 0, 0)
  )
  expect_equal(
    overlap_pairs(bank, metric = "weighted_jaccard")$weighted_jaccard,
    c(7 / 17, 0, 0)
  )
  expect_equal(
    overlap_pairs(bank, metric = "chance_z")$chance_z,
    c(1 / 3, -0.6 / sqrt(0.24), -0.6 / sqrt(0.24))
  )
})

test_that("each metric reproduces the hand values with direct coverage only", {
  bank <- make_toy_bank()
  first_pair <- function(metric) {
    overlap_pairs(bank, metric = metric, direct_only = TRUE)[[metric]][1]
  }

  expect_equal(first_pair("jaccard"), 1 / 3)
  expect_equal(first_pair("dice"), 1 / 2)
  expect_equal(first_pair("overlap_coefficient"), 1)
  expect_equal(first_pair("weighted_jaccard"), 1 / 5)
  expect_equal(first_pair("chance_z"), 0.4 / sqrt(0.24))
})

test_that("the default metric gives exactly the table and matrix of the Jaccard functions", {
  for (name in c("depression", "wellbeing")) {
    bank <- example_item_bank(name)
    for (direct_only in c(FALSE, TRUE)) {
      expect_identical(
        overlap_pairs(bank, direct_only = direct_only),
        jaccard_pairs(bank, direct_only = direct_only)
      )
      expect_identical(
        overlap_matrix(bank, direct_only = direct_only),
        jaccard_matrix(bank, direct_only = direct_only)
      )
    }
  }
})

test_that("the default summaries keep their column names and values", {
  bank <- example_item_bank("depression")

  overview <- summarise_overlap(bank)
  expect_named(overview, c(
    "n_scales", "n_items", "n_domains", "mean_jaccard", "min_jaccard",
    "max_jaccard", "n_domains_one_scale", "n_domains_all_scales"
  ))
  expect_equal(overview$mean_jaccard, mean(jaccard_pairs(bank)$jaccard))

  scale_summary <- summarise_scales(bank)
  expect_true("mean_jaccard" %in% names(scale_summary))
})

test_that("summaries of another metric are named after it and agree with the pairs", {
  bank <- example_item_bank("depression")

  for (metric in c("dice", "overlap_coefficient", "weighted_jaccard", "chance_z")) {
    pair_values <- overlap_pairs(bank, metric = metric)[[metric]]

    overview <- summarise_overlap(bank, metric = metric)
    expect_equal(overview[[paste0("mean_", metric)]], mean(pair_values))
    expect_equal(overview[[paste0("min_", metric)]], min(pair_values))
    expect_equal(overview[[paste0("max_", metric)]], max(pair_values))
    expect_false("mean_jaccard" %in% names(overview))

    scale_summary <- summarise_scales(bank, metric = metric)
    phq9_pairs <- overlap_pairs(bank, metric = metric)
    phq9_values <- phq9_pairs[[metric]][phq9_pairs$scale_a == "PHQ-9" | phq9_pairs$scale_b == "PHQ-9"]
    expect_equal(
      scale_summary[[paste0("mean_", metric)]][scale_summary$scale == "PHQ-9"],
      mean(phq9_values)
    )
  }
})

test_that("Dice is 2J / (1 + J) and orders the pairs exactly as the Jaccard index", {
  bank <- example_item_bank("depression")
  jaccard <- overlap_pairs(bank, metric = "jaccard")$jaccard
  dice <- overlap_pairs(bank, metric = "dice")$dice

  expect_equal(dice, 2 * jaccard / (1 + jaccard))
  expect_equal(rank(dice), rank(jaccard))
})

test_that("Jaccard <= Dice <= overlap coefficient for every pair", {
  bank <- example_item_bank("depression")
  jaccard <- overlap_pairs(bank, metric = "jaccard")$jaccard
  dice <- overlap_pairs(bank, metric = "dice")$dice
  overlap_coefficient <- overlap_pairs(bank, metric = "overlap_coefficient")$overlap_coefficient

  expect_true(all(jaccard <= dice + 1e-12))
  expect_true(all(dice <= overlap_coefficient + 1e-12))
})

test_that("the chance-corrected z equals the phi correlation times sqrt(N - 1)", {
  bank <- example_item_bank("depression")
  covered <- coverage_matrix(bank)
  pairs <- overlap_pairs(bank, metric = "chance_z")

  phi <- mapply(
    function(scale_a, scale_b) stats::cor(covered[, scale_a], covered[, scale_b]),
    pairs$scale_a, pairs$scale_b
  )
  expect_equal(pairs$chance_z, unname(phi) * sqrt(nrow(covered) - 1))
})

test_that("the chance-corrected z is about 0 with sd 1 when scales draw their domains at random", {
  # Simulation with a known truth: 400 pairs of scales that pick 6 and 9 of
  # 30 domains at random. Under this model the z is standardised, so its
  # mean must be near 0 and its standard deviation near 1.
  set.seed(20261218)
  domains <- paste("Domain", 1:30)
  z <- numeric(400)
  for (replicate in seq_along(z)) {
    raw <- data.frame(
      item_id = c(paste0("a", 1:6), paste0("b", 1:9), "filler"),
      scale = c(rep("A", 6), rep("B", 9), "Filler"),
      domain = c(
        sample(domains, 6),
        sample(domains, 9),
        # A third scale that covers every domain keeps N at 30 in every
        # replicate. It is not part of the pair A-B.
        paste(domains, collapse = "; ")
      ),
      stringsAsFactors = FALSE
    )
    pairs <- overlap_pairs(as_item_bank(raw), metric = "chance_z")
    z[replicate] <- pairs$chance_z[pairs$scale_a == "A" & pairs$scale_b == "B"]
  }

  expect_lt(abs(mean(z)), 0.15)
  expect_lt(abs(stats::sd(z) - 1), 0.15)
})

test_that("a scale without any counted domain gives NA where a metric has no meaning", {
  # With direct coverage only, B has no domain left: its one item is compound.
  raw <- data.frame(
    item_id = c("a1", "a2", "b1"),
    scale = c("A", "A", "B"),
    domain = c("sad", "sleep", "sad; sleep"),
    stringsAsFactors = FALSE
  )
  bank <- as_item_bank(raw)
  value <- function(metric) overlap_pairs(bank, metric = metric, direct_only = TRUE)[[metric]]

  expect_equal(value("jaccard"), 0)
  expect_equal(value("dice"), 0)
  expect_true(is.na(value("overlap_coefficient")))
  expect_equal(value("weighted_jaccard"), 0)
  expect_true(is.na(value("chance_z")))
})

test_that("a scale that covers every domain has no chance-corrected z", {
  raw <- data.frame(
    item_id = c("a1", "a2", "b1"),
    scale = c("A", "A", "B"),
    domain = c("sad", "sleep", "sad"),
    stringsAsFactors = FALSE
  )
  pairs <- overlap_pairs(as_item_bank(raw), metric = "chance_z")

  expect_true(is.na(pairs$chance_z))
})

test_that("overlap_matrix() is symmetric with the right diagonal", {
  bank <- make_toy_bank()

  for (metric in c("dice", "overlap_coefficient", "weighted_jaccard")) {
    overlap <- overlap_matrix(bank, metric = metric)
    expect_equal(overlap, t(overlap))
    expect_equal(unname(diag(overlap)), c(1, 1, 1))
  }

  z <- overlap_matrix(bank, metric = "chance_z")
  expect_equal(z, t(z))
  expect_true(all(is.na(diag(z))))
  expect_equal(z["A", "B"], 1 / 3)
})

test_that("an unknown metric stops with the list of metrics", {
  expect_error(overlap_pairs(make_toy_bank(), metric = "cosine"), "should be one of")
  expect_error(check_metrics(c("jaccard", "cosine")), "Choose from: jaccard, dice")
})
