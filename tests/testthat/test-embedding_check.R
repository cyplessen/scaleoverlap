# The toy bank, its embeddings and the values expected by hand are drawn in
# helper-toy_bank.R.

halfway <- 1 / sqrt(2)

run_toy_check <- function(...) {
  suppressMessages(check_embedding(
    bank = make_toy_embedding_bank(),
    embeddings = make_toy_embeddings(),
    theme_bank = make_toy_theme_bank(),
    language = make_toy_language(),
    ...
  ))
}

find_item_pair <- function(item_pairs, item_a, item_b) {
  item_pairs[item_pairs$item_a == item_a & item_pairs$item_b == item_b, ]
}

find_scale_pair <- function(scale_pairs, scale_a, scale_b) {
  scale_pairs[scale_pairs$scale_a == scale_a & scale_pairs$scale_b == scale_b, ]
}


# ---- the AUC -----------------------------------------------------------------

test_that("the AUC is right for separated, identical and tied groups", {
  expect_equal(compute_auc(c(3, 4), c(1, 2)), 1)
  expect_equal(compute_auc(c(1, 2), c(3, 4)), 0)
  expect_equal(compute_auc(c(1, 2), c(1, 2)), 0.5)
  # By hand: 2 beats 1 and ties with 2, so (1 + 0.5) / 2.
  expect_equal(compute_auc(2, c(1, 2)), 0.75)
  expect_true(is.na(compute_auc(numeric(0), c(1, 2))))
  expect_true(is.na(compute_auc(c(1, 2), numeric(0))))
})

test_that("the AUC agrees with the Wilcoxon statistic of base R", {
  set.seed(3)
  larger_group <- stats::rnorm(30, mean = 0.5)
  smaller_group <- stats::rnorm(40)
  wilcoxon <- stats::wilcox.test(larger_group, smaller_group)$statistic
  expect_equal(compute_auc(larger_group, smaller_group), unname(wilcoxon) / (30 * 40))
})


# ---- the pairs of items ------------------------------------------------------

test_that("pairs are built across scales only and without items that have no embedding", {
  check <- run_toy_check()
  # Five items with an embedding give ten pairs; a1-a2 and b1-b2 are within a
  # scale.
  expect_equal(nrow(check$item_pairs), 8)
  expect_true(all(check$item_pairs$scale_a != check$item_pairs$scale_b))
  expect_false("c2" %in% c(check$item_pairs$item_a, check$item_pairs$item_b))
  expect_equal(check$items_without_embedding, "c2")
  expect_equal(check$overview$n_scales, 3)
  expect_equal(check$overview$n_items, 5)
  expect_equal(check$overview$n_item_pairs, 8)
})

test_that("items without an embedding are named in a message", {
  expect_message(
    check_embedding(make_toy_embedding_bank(), make_toy_embeddings()),
    "1 of 6 items have no embedding"
  )
})

test_that("cosine does not depend on the length of a vector", {
  item_pairs <- run_toy_check()$item_pairs
  expect_equal(find_item_pair(item_pairs, "a1", "b1")$cosine, 1)
  expect_equal(find_item_pair(item_pairs, "a2", "b2")$cosine, 1)
  expect_equal(find_item_pair(item_pairs, "a1", "b2")$cosine, 0)
  expect_equal(find_item_pair(item_pairs, "a1", "c1")$cosine, halfway)
})

test_that("the relation of a pair follows the codes, also for a compound item", {
  item_pairs <- run_toy_check()$item_pairs
  relation_of <- function(item_a, item_b) {
    as.character(find_item_pair(item_pairs, item_a, item_b)$relation)
  }
  expect_equal(relation_of("a1", "b1"), "Same domain")
  # b1 is Sad mood and Crying; it shares Crying with c1.
  expect_equal(relation_of("b1", "c1"), "Same domain")
  expect_equal(relation_of("a1", "c1"), "Same theme, different domain")
  expect_equal(relation_of("a2", "b2"), "Same theme, different domain")
  expect_equal(relation_of("a2", "b1"), "Different theme")
})

test_that("the language of the items marks the pairs in the same language", {
  item_pairs <- run_toy_check()$item_pairs
  expect_equal(sum(item_pairs$same_language), 2)
  expect_true(find_item_pair(item_pairs, "a1", "c1")$same_language)
  expect_false(find_item_pair(item_pairs, "a1", "b1")$same_language)
})

test_that("the order of the rows and extra rows of the embeddings do not matter", {
  embeddings <- make_toy_embeddings()
  shuffled <- rbind(not_in_bank = c(5, 5), embeddings[c("c1", "b2", "a1", "b1", "a2"), ])
  check_shuffled <- suppressMessages(check_embedding(
    make_toy_embedding_bank(), shuffled,
    theme_bank = make_toy_theme_bank(), language = make_toy_language()
  ))
  expect_equal(check_shuffled, run_toy_check())
})

test_that("the earlier scale of the bank is always scale_a, also when items are not sorted", {
  raw <- data.frame(
    item_id = c("a1", "b1", "a2", "b2"),
    scale = c("A", "B", "A", "B"),
    domain = c("sad", "sad", "sleep", "sleep"),
    stringsAsFactors = FALSE
  )
  embeddings <- rbind(a1 = c(1, 0), b1 = c(1, 0.1), a2 = c(0, 1), b2 = c(0.1, 1))
  check <- check_embedding(as_item_bank(raw), embeddings)
  expect_equal(unique(check$item_pairs$scale_a), "A")
  expect_equal(unique(check$item_pairs$scale_b), "B")
  expect_equal(nrow(check$item_pairs), 4)
})


# ---- the summaries -----------------------------------------------------------

test_that("the summary by relation gives the means computed by hand", {
  similarity <- run_toy_check()$similarity
  expect_equal(
    as.character(similarity$relation),
    c("Same domain", "Same theme, different domain", "Different theme")
  )
  expect_equal(similarity$n_pairs, c(2, 2, 4))
  expect_equal(
    similarity$mean_cosine,
    c((1 + halfway) / 2, (1 + halfway) / 2, halfway / 2)
  )
})

test_that("a level without pairs is reported with zero pairs and no mean", {
  item_pairs <- run_toy_check()$item_pairs
  only_different <- item_pairs[item_pairs$relation == "Different theme", ]
  similarity <- summarise_similarity_by_relation(only_different)
  expect_equal(similarity$n_pairs, c(0, 0, 4))
  expect_true(all(is.na(similarity$mean_cosine[1:2])))
})

test_that("the overview gives the AUCs computed by hand", {
  overview <- run_toy_check()$overview
  # Same domain {1, 0.71} against the six others {0, 0, 0.71, 0.71, 0.71, 1}:
  # 5.5 + 3.5 wins out of 12 comparisons.
  expect_equal(overview$auc_domain, 0.75)
  # Same theme {1, 1, 0.71, 0.71} against different theme {0, 0, 0.71, 0.71}:
  # 14 wins out of 16.
  expect_equal(overview$auc_theme, 0.875)
  # Within a theme, same domain {1, 0.71} against different domain {1, 0.71}.
  expect_equal(overview$auc_domain_within_theme, 0.5)
})

test_that("leaving out a scale uses only the pairs of the other scales", {
  check <- run_toy_check()
  auc_without <- stats::setNames(
    check$leave_one_scale_out$auc_domain,
    check$leave_one_scale_out$scale_left_out
  )
  # Without C: a1-b1 (same domain, 1) against a1-b2 (0), a2-b1 (0), a2-b2 (1).
  expect_equal(unname(auc_without["C"]), 2.5 / 3)
  # Without A: b1-c1 (same domain) and b2-c1 have the same cosine.
  expect_equal(unname(auc_without["A"]), 0.5)
  # Without B no pair shares a domain.
  expect_true(is.na(auc_without["B"]))
  # The overview gives the range of the values that exist.
  expect_equal(check$overview$auc_without_one_scale_min, 0.5)
  expect_equal(check$overview$auc_without_one_scale_max, 2.5 / 3)
})

test_that("the agreement within pairs of scales pools the comparisons by hand", {
  check <- run_toy_check()
  # A and B: a1-b1 (same domain, 1) against 0, 0 and 1: 2.5 of 3 comparisons.
  # B and C: b1-c1 (same domain) against b2-c1, equal cosines: 0.5 of 1.
  # A and C have no pair in the same domain and do not enter.
  expect_equal(check$overview$auc_within_scale_pairs, (2.5 + 0.5) / (3 + 1))

  within_scale_pairs <- compute_auc_within_scale_pairs(check$item_pairs)
  expect_equal(within_scale_pairs$n_scale_pairs, 2)
  expect_equal(within_scale_pairs$n_scale_pairs_total, 3)
  # With pairs of one kind only there is nothing to compare.
  only_different <- check$item_pairs[!check$item_pairs$same_domain, ]
  expect_true(is.na(compute_auc_within_scale_pairs(only_different)$auc))
})

test_that("a difference between pairs of scales does not count as agreement within them", {
  # Two pairs of scales. In the first every pair of items shares a domain and
  # is very similar; in the second none shares a domain and none is similar.
  # Over all pairs similarity separates the two kinds perfectly, but only
  # because the pairs of scales differ. Within a pair of scales there is
  # nothing to compare.
  between_only <- data.frame(
    item_a = c("a1", "a2", "c1", "c2"), item_b = c("b1", "b2", "d1", "d2"),
    scale_a = c("A", "A", "C", "C"), scale_b = c("B", "B", "D", "D"),
    cosine = c(0.9, 0.8, 0.2, 0.1), same_domain = c(TRUE, TRUE, FALSE, FALSE),
    stringsAsFactors = FALSE
  )
  expect_equal(summarise_agreement(between_only)$auc_domain, 1)
  expect_true(is.na(compute_auc_within_scale_pairs(between_only)$auc))
  expect_equal(compute_auc_within_scale_pairs(between_only)$n_scale_pairs, 0)
})


# ---- the level of scales -----------------------------------------------------

test_that("the similarity of two scales is the mean over their item pairs and the mean best match", {
  scale_pairs <- run_toy_check()$scale_pairs
  expect_equal(nrow(scale_pairs), 3)

  a_and_b <- find_scale_pair(scale_pairs, "A", "B")
  # Cosines 1, 0, 0, 1; every one of the four items has a perfect match.
  expect_equal(a_and_b$n_item_pairs, 4)
  expect_equal(a_and_b$mean_cosine, 0.5)
  expect_equal(a_and_b$mean_best_match, 1)

  a_and_c <- find_scale_pair(scale_pairs, "A", "C")
  expect_equal(a_and_c$mean_cosine, halfway)
  expect_equal(a_and_c$mean_best_match, halfway)
})

test_that("the cosine of the mean vectors compares two scales as wholes", {
  # In the toy bank A and B each hold one item in either direction and the
  # one item of C lies halfway, so all three mean vectors point the same way.
  scale_pairs <- run_toy_check()$scale_pairs
  expect_equal(scale_pairs$cosine_of_means, c(1, 1, 1))

  # Other vectors, so that the scales differ: both items of A point right, B
  # has one item in either direction, C points up. b2 is five times as long
  # as the other items, which must not matter.
  embeddings <- rbind(a1 = c(1, 0), a2 = c(1, 0), b1 = c(1, 0), b2 = c(0, 5), c1 = c(0, 1))
  scale_pairs <- suppressMessages(check_embedding(make_toy_embedding_bank(), embeddings))$scale_pairs
  expect_equal(find_scale_pair(scale_pairs, "A", "B")$cosine_of_means, halfway)
  expect_equal(find_scale_pair(scale_pairs, "A", "C")$cosine_of_means, 0)
  expect_equal(find_scale_pair(scale_pairs, "B", "C")$cosine_of_means, halfway)
  # It is not the mean over the pairs of items: A and B have the cosines
  # 1, 0, 1 and 0.
  expect_equal(find_scale_pair(scale_pairs, "A", "B")$mean_cosine, 0.5)
})

test_that("mean vectors that cancel out give no cosine", {
  right <- c(1, 0)
  left <- c(-1, 0)
  up <- c(0, 1)
  expect_equal(compute_cosine_of_means(rbind(right, up), rbind(right)), halfway)
  expect_true(is.na(compute_cosine_of_means(rbind(right, left), rbind(up))))
})

test_that("with same_language_only the mean vector rests on the items that have a partner", {
  # Scale A has an English item that points right and a German item that
  # points up. Scale B has one English item that points right.
  raw <- data.frame(
    item_id = c("a1", "a2", "b1"),
    scale = c("A", "A", "B"),
    domain = c("sad", "sleep", "sad"),
    stringsAsFactors = FALSE
  )
  embeddings <- rbind(a1 = c(1, 0), a2 = c(0, 1), b1 = c(1, 0))
  language <- c(a1 = "en", a2 = "de", b1 = "en")

  all_pairs <- check_embedding(as_item_bank(raw), embeddings, language = language)
  expect_equal(all_pairs$scale_pairs$cosine_of_means, halfway)

  # a2 has no German partner in B, so A is its English item alone.
  same_language <- check_embedding(
    as_item_bank(raw), embeddings, language = language, same_language_only = TRUE
  )
  expect_equal(same_language$scale_pairs$cosine_of_means, 1)
})

test_that("the Jaccard index of the whole bank stands next to the similarity", {
  scale_pairs <- run_toy_check()$scale_pairs
  # c2 has no embedding, but its domain (Sleep) counts for the index of C.
  expect_equal(find_scale_pair(scale_pairs, "A", "B")$jaccard, 1 / 4)
  expect_equal(find_scale_pair(scale_pairs, "A", "C")$jaccard, 0)
  expect_equal(find_scale_pair(scale_pairs, "B", "C")$jaccard, 2 / 3)
  # Every scale covers both themes.
  expect_equal(scale_pairs$jaccard_theme, c(1, 1, 1))

  # The same values as jaccard_pairs(), whatever the order of the two scales.
  jaccard_table <- jaccard_pairs(make_toy_embedding_bank())
  reversed <- data.frame(scale_a = c("C", "B"), scale_b = c("A", "A"))
  expect_equal(look_up_jaccard(reversed, jaccard_table), c(0, 1 / 4))
})

test_that("the correlation at the level of scales is a rank correlation", {
  scale_pairs <- data.frame(
    mean_best_match = c(0.2, 0.5, 0.9, 0.95),
    mean_cosine = c(0.4, 0.3, 0.2, 0.1),
    cosine_of_means = c(0.5, 0.6, 0.8, 0.7)
  )
  # The Jaccard index rises with the best match and falls with the mean. The
  # cosine of the means swaps its two highest ranks: 1 - 6 * 2 / (4 * 15).
  scale_level <- summarise_scale_level(c(0, 0.1, 0.2, 0.8), scale_pairs, coding = "domain")
  expect_equal(scale_level$n_scale_pairs, 4)
  expect_equal(scale_level$cor_best_match, 1)
  expect_equal(scale_level$cor_mean_cosine, -1)
  expect_equal(scale_level$cor_cosine_of_means, 0.8)

  # By hand for the toy bank: the ranks of the Jaccard index (2, 1, 3) and of
  # the best match (3, 1.5, 1.5) do not go together.
  check <- run_toy_check()
  expect_equal(check$scale_level$coding, c("domain", "theme"))
  expect_equal(check$scale_level$cor_best_match[1], 0)
  # All theme indices are 1, so there is nothing to correlate.
  expect_true(is.na(check$scale_level$cor_best_match[2]))
})

test_that("domain coherence is the mean cosine of the pairs inside a domain", {
  coherence <- run_toy_check(min_pairs = 1)$domains
  # Fatigue has one item with an embedding and Sleep one (c2 has none): no
  # pairs.
  expect_equal(coherence$domain, c("Crying", "Sad mood"))
  expect_equal(coherence$n_pairs, c(1, 1))
  expect_equal(coherence$mean_cosine, c(halfway, 1))
  expect_equal(nrow(run_toy_check()$domains), 0)
})


# ---- options -----------------------------------------------------------------

test_that("without themes the relation has two levels and the theme columns are empty", {
  check <- suppressMessages(check_embedding(make_toy_embedding_bank(), make_toy_embeddings()))
  expect_equal(levels(check$item_pairs$relation), c("Same domain", "Different domain"))
  expect_equal(check$similarity$n_pairs, c(2, 6))
  expect_equal(check$overview$auc_domain, 0.75)
  expect_true(is.na(check$overview$auc_theme))
  expect_true(is.na(check$overview$auc_domain_within_theme))
  expect_false("jaccard_theme" %in% names(check$scale_pairs))
  expect_equal(check$scale_level$coding, "domain")
})

test_that("same_language_only keeps the pairs in the same language", {
  check <- run_toy_check(same_language_only = TRUE)
  # a1-c1 and a2-c1 are the two English pairs; no German items meet across
  # scales.
  expect_equal(check$overview$n_item_pairs, 2)
  expect_equal(check$overview$n_scales, 2)
  expect_true(all(check$item_pairs$same_language))
  # Neither pair shares a domain, so there is no AUC.
  expect_true(is.na(check$overview$auc_domain))
})

test_that("two scales give a result without a leave-one-out range", {
  raw <- data.frame(
    item_id = c("a1", "a2", "b1", "b2"),
    scale = c("A", "A", "B", "B"),
    domain = c("sad", "sleep", "sad", "sleep"),
    stringsAsFactors = FALSE
  )
  embeddings <- rbind(a1 = c(1, 0), a2 = c(0, 1), b1 = c(1, 0.1), b2 = c(0.1, 1))
  expect_no_warning(check <- check_embedding(as_item_bank(raw), embeddings))
  expect_equal(check$overview$auc_domain, 1)
  expect_true(is.na(check$overview$auc_without_one_scale_min))
  expect_true(is.na(check$overview$auc_without_one_scale_max))
  expect_true(is.na(check$scale_level$cor_best_match))
})


# ---- input that cannot be checked --------------------------------------------

test_that("embeddings that are no usable matrix give a clear error", {
  bank <- make_toy_embedding_bank()
  embeddings <- make_toy_embeddings()

  expect_error(check_embedding(bank, as.data.frame(embeddings)), "numeric matrix")
  expect_error(check_embedding(bank, unname(embeddings)), "row names")
  duplicated_rows <- embeddings
  rownames(duplicated_rows)[2] <- "a1"
  expect_error(check_embedding(bank, duplicated_rows), "row names")
  with_missing <- embeddings
  with_missing["a1", 1] <- NA
  expect_error(check_embedding(bank, with_missing), "missing values")
  with_zeros <- embeddings
  with_zeros["b2", ] <- 0
  expect_error(check_embedding(bank, with_zeros), "only zeros: b2")
})

test_that("embeddings that do not match the bank give a clear error", {
  bank <- make_toy_embedding_bank()
  other_ids <- make_toy_embeddings()
  rownames(other_ids) <- paste0("x", 1:5)
  expect_error(suppressMessages(check_embedding(bank, other_ids)), "Fewer than two scales")
  # Items of one scale only cannot form a pair across scales.
  one_scale <- make_toy_embeddings()[c("a1", "a2"), ]
  expect_error(suppressMessages(check_embedding(bank, one_scale)), "Fewer than two scales")
})

test_that("item ids shared by two scales are refused", {
  raw <- data.frame(
    item_id = c("item_1", "item_2", "item_1", "item_2"),
    scale = c("A", "A", "B", "B"),
    domain = c("sad", "sleep", "sad", "sleep"),
    stringsAsFactors = FALSE
  )
  embeddings <- rbind(item_1 = c(1, 0), item_2 = c(0, 1))
  expect_error(check_embedding(as_item_bank(raw), embeddings), "unique across scales")
})

test_that("a theme bank that is not a coarser coding of the same items is refused", {
  bank <- make_toy_embedding_bank()
  embeddings <- make_toy_embeddings()

  without_c1 <- make_toy_theme_bank()
  without_c1 <- without_c1[without_c1$item_id != "c1", ]
  expect_error(
    suppressMessages(check_embedding(bank, embeddings, theme_bank = without_c1)),
    "must hold every item"
  )

  # a1 and b1 share the domain Sad mood, so they cannot be in two themes.
  not_nested <- make_toy_theme_bank()
  not_nested$domain[not_nested$item_id == "b1"] <- "Body"
  expect_error(
    suppressMessages(check_embedding(bank, embeddings, theme_bank = not_nested)),
    "coarser coding"
  )
})

test_that("language must cover the items and same_language_only needs it", {
  bank <- make_toy_embedding_bank()
  embeddings <- make_toy_embeddings()
  expect_error(
    suppressMessages(check_embedding(bank, embeddings, language = c(a1 = "en"))),
    "`language` must be named"
  )
  expect_error(
    check_embedding(bank, embeddings, same_language_only = TRUE),
    "needs `language`"
  )
})


# ---- simulation with a known truth -------------------------------------------

test_that("the check recovers a known truth and finds nothing in noise", {
  with_signal <- simulate_embedding_check(domain_signal = 3, seed = 1)
  check_with_signal <- check_embedding(with_signal$bank, with_signal$embeddings)
  # 48 items give 1128 pairs; the 4 x 66 pairs within a scale are left out.
  expect_equal(check_with_signal$overview$n_item_pairs, 1128 - 4 * 66)
  expect_gt(check_with_signal$overview$auc_domain, 0.95)
  expect_gt(check_with_signal$overview$auc_within_scale_pairs, 0.95)
  expect_gt(check_with_signal$overview$auc_without_one_scale_min, 0.95)

  noise_only <- simulate_embedding_check(domain_signal = 0, seed = 2)
  auc_noise_only <- check_embedding(noise_only$bank, noise_only$embeddings)$overview$auc_domain
  expect_gt(auc_noise_only, 0.4)
  expect_lt(auc_noise_only, 0.6)
})

test_that("the example banks of the package can be checked", {
  bank <- example_item_bank("depression")
  items <- bank[!duplicated(bank$item_id), ]
  set.seed(4)
  embeddings <- matrix(stats::rnorm(nrow(items) * 10), ncol = 10)
  rownames(embeddings) <- items$item_id

  check <- check_embedding(bank, embeddings)
  expect_equal(check$overview$n_scales, nlevels(bank$scale))
  expect_equal(check$overview$n_items, nrow(items))
  expect_equal(nrow(check$scale_pairs), nrow(jaccard_pairs(bank)))
  expect_equal(check$scale_pairs$jaccard, jaccard_pairs(bank)$jaccard)
})
