test_that("coverage_table() has one row per covered scale-domain pair", {
  coverage <- coverage_table(make_toy_bank())

  # A covers 3 domains, B covers 3, C covers 1.
  expect_equal(nrow(coverage), 7)

  b_sleep <- coverage[coverage$scale == "B" & coverage$domain == "sleep", ]
  expect_equal(as.character(b_sleep$coverage), "indirect")

  a_sleep <- coverage[coverage$scale == "A" & coverage$domain == "sleep", ]
  expect_equal(as.character(a_sleep$coverage), "direct")
})

test_that("one direct item is enough for direct coverage", {
  raw <- data.frame(
    item_id = c("a1", "a2"), scale = "A",
    domain = c("sad", "sad; guilt"),
    stringsAsFactors = FALSE
  )
  coverage <- coverage_table(as_item_bank(raw))
  sad <- coverage[coverage$domain == "sad", ]

  expect_true(sad$direct)
  expect_equal(sad$n_items, 2)
})

test_that("coverage_matrix() matches the hand-drawn table", {
  covered <- coverage_matrix(make_toy_bank())

  expect_equal(dim(covered), c(5, 3))
  expect_equal(unname(covered["sad", ]), c(TRUE, TRUE, FALSE))
  expect_equal(unname(covered["appetite", ]), c(FALSE, TRUE, FALSE))
  expect_equal(unname(covered["guilt", ]), c(FALSE, FALSE, TRUE))
})

test_that("direct_only keeps the shape of the matrix", {
  covered <- coverage_matrix(make_toy_bank(), direct_only = TRUE)

  expect_equal(dim(covered), c(5, 3))
  # B covers sleep and appetite only through a compound item.
  expect_equal(unname(covered[, "B"]), c(TRUE, FALSE, FALSE, FALSE, FALSE))
})

test_that("jaccard_pairs() reproduces the values computed by hand", {
  pairs <- jaccard_pairs(make_toy_bank())

  expect_equal(nrow(pairs), 3)
  expect_equal(pairs$scale_a, c("A", "A", "B"))
  expect_equal(pairs$scale_b, c("B", "C", "C"))
  expect_equal(pairs$n_shared, c(2, 0, 0))
  expect_equal(pairs$n_union, c(4, 4, 4))
  expect_equal(pairs$jaccard, c(0.5, 0, 0))
})

test_that("direct_only lowers the overlap as computed by hand", {
  pairs <- jaccard_pairs(make_toy_bank(), direct_only = TRUE)

  expect_equal(pairs$jaccard[1], 1 / 3)
})

test_that("jaccard_matrix() is symmetric, has a unit diagonal and agrees with the pairs", {
  overlap <- jaccard_matrix(make_toy_bank())

  expect_equal(overlap, t(overlap))
  expect_equal(unname(diag(overlap)), c(1, 1, 1))
  expect_equal(overlap["A", "B"], 0.5)
  expect_equal(overlap["C", "A"], 0)
})

test_that("identical scales have a Jaccard index of 1", {
  raw <- data.frame(
    item_id = c("a1", "a2", "b1", "b2"),
    scale = c("A", "A", "B", "B"),
    domain = c("sad", "guilt", "guilt", "sad"),
    stringsAsFactors = FALSE
  )

  expect_equal(jaccard_pairs(as_item_bank(raw))$jaccard, 1)
})

test_that("same_construct is filled when constructs are given", {
  raw <- data.frame(
    item_id = c("a1", "b1", "c1"),
    scale = c("A", "B", "C"),
    construct = c("Meaning", "Meaning", "Happiness"),
    domain = c("purpose", "purpose", "joy"),
    stringsAsFactors = FALSE
  )
  pairs <- jaccard_pairs(as_item_bank(raw))

  expect_equal(pairs$same_construct, c(TRUE, FALSE, FALSE))
  expect_true(all(is.na(jaccard_pairs(make_toy_bank())$same_construct)))
})

test_that("summarise_scales() counts items, domains and unique domains", {
  scales <- summarise_scales(make_toy_bank())

  expect_equal(as.character(scales$scale), c("A", "B", "C"))
  expect_equal(scales$n_items, c(3, 2, 1))
  expect_equal(scales$n_domains, c(3, 3, 1))
  # fatigue is unique to A, appetite to B, guilt to C.
  expect_equal(scales$n_unique_domains, c(1, 1, 1))
  # A: mean(0.5, 0), B: mean(0.5, 0), C: mean(0, 0).
  expect_equal(scales$mean_jaccard, c(0.25, 0.25, 0))
})

test_that("summarise_domains() sorts by the number of scales", {
  domains <- summarise_domains(make_toy_bank())

  # sad: 2 scales, both direct. sleep: 2 scales, 1 direct. Then alphabetical.
  expect_equal(domains$domain, c("sad", "sleep", "fatigue", "guilt", "appetite"))
  expect_equal(domains$n_scales, c(2, 2, 1, 1, 1))
  expect_equal(domains$n_direct, c(2, 1, 1, 1, 0))
  expect_equal(domains$scales[1], "A, B")
})

test_that("summarise_overlap() gives the headline numbers", {
  overview <- summarise_overlap(make_toy_bank())

  expect_equal(overview$n_scales, 3)
  expect_equal(overview$n_items, 6)
  expect_equal(overview$n_domains, 5)
  expect_equal(overview$mean_jaccard, 0.5 / 3)
  expect_equal(overview$min_jaccard, 0)
  expect_equal(overview$max_jaccard, 0.5)
  expect_equal(overview$n_domains_one_scale, 3)
  expect_equal(overview$n_domains_all_scales, 0)
})

test_that("a filtered bank forgets the scales that were removed", {
  bank <- make_toy_bank()
  two_scales <- bank[bank$scale != "C", ]

  expect_equal(colnames(coverage_matrix(two_scales)), c("A", "B"))
  expect_equal(nrow(jaccard_pairs(two_scales)), 1)
  # guilt belonged to C only and is gone with it.
  expect_equal(summarise_overlap(two_scales)$n_domains, 4)
})

test_that("functions that compare scales refuse a single scale", {
  bank <- make_toy_bank()
  one_scale <- bank[bank$scale == "A", ]

  expect_error(jaccard_pairs(one_scale), "at least 2 scales")
  expect_error(summarise_overlap(one_scale), "at least 2 scales")
  # Describing a single scale is still possible.
  expect_equal(nrow(coverage_table(one_scale)), 3)
})

test_that("non item banks are rejected", {
  expect_error(coverage_table(data.frame(x = 1)), "item bank")
  expect_error(coverage_table("text"), "item bank")
})

test_that("the depression example gives the documented overlap", {
  overview <- summarise_overlap(example_item_bank("depression"))

  # Values computed independently in Python from the same CSV file.
  expect_equal(overview$n_items, 143)
  expect_equal(overview$n_domains, 52)
  expect_equal(round(overview$mean_jaccard, 3), 0.434)
  expect_equal(round(overview$min_jaccard, 2), 0.26)
  expect_equal(round(overview$max_jaccard, 2), 0.73)
  expect_equal(overview$n_domains_one_scale, 21)
  expect_equal(overview$n_domains_all_scales, 5)
})

test_that("the seven scales of Fried (2017) reproduce the tables of that paper", {
  depression <- example_item_bank("depression")
  bank <- depression[depression$scale != "PHQ-9", ]
  overview <- summarise_overlap(bank)

  # 52 symptoms, 21 of them in one scale only and 6 in all seven.
  expect_equal(overview$n_domains, 52)
  expect_equal(overview$n_domains_one_scale, 21)
  expect_equal(overview$n_domains_all_scales, 6)

  # Table 1: number of symptoms that appear in 1, 2, ..., 7 scales.
  scales_per_symptom <- table(summarise_domains(bank)$n_scales)
  expect_equal(as.vector(scales_per_symptom), c(21, 5, 7, 7, 2, 4, 6))

  # Table 2: number of symptoms each scale captures.
  scale_summary <- summarise_scales(bank)
  symptoms_captured <- scale_summary$n_domains
  names(symptoms_captured) <- scale_summary$scale
  expect_equal(
    symptoms_captured[c("IDS", "QIDS", "BDI", "CES-D", "SDS", "MADRS", "HRSD")],
    c(IDS = 33, QIDS = 20, BDI = 25, `CES-D` = 21, SDS = 23, MADRS = 12, HRSD = 22)
  )

  # Table 3: the Jaccard index of every pair of scales.
  published <- rbind(
    c(1.00, 0.61, 0.53, 0.26, 0.51, 0.29, 0.57),
    c(0.61, 1.00, 0.61, 0.28, 0.43, 0.39, 0.50),
    c(0.53, 0.61, 1.00, 0.35, 0.50, 0.37, 0.42),
    c(0.26, 0.28, 0.35, 1.00, 0.33, 0.38, 0.26),
    c(0.51, 0.43, 0.50, 0.33, 1.00, 0.35, 0.45),
    c(0.29, 0.39, 0.37, 0.38, 0.35, 1.00, 0.31),
    c(0.57, 0.50, 0.42, 0.26, 0.45, 0.31, 1.00)
  )
  order_of_table <- c("IDS", "QIDS", "BDI", "CES-D", "SDS", "MADRS", "HRSD")
  ours <- jaccard_matrix(bank)[order_of_table, order_of_table]
  expect_equal(unname(round(ours, 2)), published)

  # The corrigendum (Fried, 2020): the paper reported a mean overlap of 0.36
  # because the zero diagonal of the 7 x 7 matrix was part of the average.
  # The corrected mean is 0.41, which is what summarise_overlap() returns.
  pairs <- jaccard_pairs(bank)
  expect_equal(round(2 * sum(pairs$jaccard) / 49, 2), 0.36)
  expect_equal(round(overview$mean_jaccard, 2), 0.41)

  # The corrected mean overlap of each scale with the six others.
  corrected <- c(
    IDS = 0.46, QIDS = 0.47, BDI = 0.46, `CES-D` = 0.31, SDS = 0.43,
    MADRS = 0.35, HRSD = 0.42
  )
  scale_summary <- summarise_scales(bank)
  ours_per_scale <- round(scale_summary$mean_jaccard, 2)
  names(ours_per_scale) <- as.character(scale_summary$scale)
  expect_equal(ours_per_scale[names(corrected)], corrected)
})

test_that("the depression update example gives the documented overlap", {
  bank <- example_item_bank("depression_update")
  overview <- summarise_overlap(bank)

  # Values computed independently in Python from the same CSV file.
  expect_equal(overview$n_scales, 18)
  expect_equal(overview$n_items, 313)
  expect_equal(overview$n_domains, 74)
  expect_equal(round(overview$mean_jaccard, 3), 0.246)
  expect_equal(overview$min_jaccard, 0)
  expect_equal(round(overview$max_jaccard, 2), 0.73)
  expect_equal(overview$n_domains_one_scale, 23)
  expect_equal(overview$n_domains_all_scales, 0)

  # Same construct: 120 pairs among the sixteen depression scales and the
  # pair of the two male-specific scales.
  pairs <- jaccard_pairs(bank)
  expect_equal(sum(pairs$same_construct), 121)
  expect_equal(round(mean(pairs$jaccard[pairs$same_construct]), 3), 0.282)
  expect_equal(round(mean(pairs$jaccard[!pairs$same_construct]), 3), 0.113)
})

test_that("the wellbeing example gives the documented overlap", {
  overview <- summarise_overlap(example_item_bank("wellbeing"))

  expect_equal(overview$n_items, 75)
  expect_equal(overview$n_domains, 38)
  expect_equal(round(overview$mean_jaccard, 3), 0.041)
  expect_equal(overview$n_domains_one_scale, 26)
})

test_that("the masculinity example gives the documented overlap", {
  bank <- example_item_bank("masculinity")
  overview <- summarise_overlap(bank)

  # Values computed independently in Python from the same CSV file.
  expect_equal(overview$n_items, 173)
  expect_equal(overview$n_domains, 51)
  expect_equal(round(overview$mean_jaccard, 3), 0.072)
  expect_equal(overview$min_jaccard, 0)
  expect_equal(round(overview$max_jaccard, 3), 0.3)
  expect_equal(overview$n_domains_one_scale, 35)
  expect_equal(overview$n_domains_all_scales, 0)

  # 16 of the 36 pairs share no domain at all. The GRDS and the PMB share
  # none with any other scale.
  pairs <- jaccard_pairs(bank)
  expect_equal(sum(pairs$jaccard == 0), 16)
  scale_summary <- summarise_scales(bank)
  without_overlap <- as.character(scale_summary$scale[scale_summary$mean_jaccard == 0])
  expect_equal(without_overlap, c("GRDS", "PMB"))
})
