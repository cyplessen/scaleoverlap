# Tests of compare_codings(): kappa computed by hand on a toy coding of four
# items, a coding into groups of its own, and the choice of pairs.

make_coding <- function(domains, item_ids = paste0("i", seq_along(domains))) {
  as_item_bank(data.frame(
    item_id = item_ids,
    scale = "S",
    domain = domains,
    stringsAsFactors = FALSE
  ))
}

test_that("link kappa and pair kappa agree with values computed by hand", {
  rater_a <- make_coding(c("x", "x", "y", "z"))
  rater_b <- make_coding(c("x", "y", "y", "z"))
  agreement <- compare_codings(list(rater_a = rater_a, rater_b = rater_b))

  expect_equal(nrow(agreement), 1)
  expect_equal(agreement$n_items, 4)
  expect_equal(agreement$n_shared_domains, 3)
  # Items 1, 3 and 4 have the same domains.
  expect_equal(agreement$share_identical, 3 / 4)
  # 12 item-domain decisions: 10 agree; each rater links 4 of 12, so chance
  # agreement is (1/3)^2 + (2/3)^2 = 5/9. Kappa = (10/12 - 5/9) / (4/9).
  expect_equal(agreement$link_kappa, (10 / 12 - 5 / 9) / (1 - 5 / 9))
  # 6 pairs of items: rater A puts items 1 and 2 together, rater B items 2
  # and 3. They agree on 4 of 6 pairs; chance agreement (1/6)^2 + (5/6)^2.
  expect_equal(agreement$pair_kappa, (4 / 6 - 26 / 36) / (1 - 26 / 36))
})

test_that("a coding into groups of its own is compared by pairs of items only", {
  consensus <- make_coding(c("x", "x", "y", "z"))
  # The same grouping of the items under other names, as a language model
  # sorting the items blind would give.
  model <- make_coding(c("group 1", "group 1", "group 2", "group 3"))
  agreement <- compare_codings(list(consensus = consensus, model = model))

  expect_equal(agreement$n_shared_domains, 0)
  expect_true(is.na(agreement$link_kappa))
  expect_true(is.na(agreement$share_identical))
  expect_equal(agreement$pair_kappa, 1)
})

test_that("codings into groups of their own give pair kappa only", {
  consensus <- make_coding(c("x", "x", "y", "z"))
  # Two group names happen to match the domains of the consensus.
  model <- make_coding(c("x", "x", "group 2", "z"))
  with_names <- compare_codings(list(consensus = consensus, model = model))
  expect_false(is.na(with_names$link_kappa))

  own_groups <- compare_codings(list(consensus = consensus, model = model), same_domains = FALSE)
  expect_true(is.na(own_groups$link_kappa))
  expect_true(is.na(own_groups$share_identical))
  expect_equal(own_groups$pair_kappa, with_names$pair_kappa)
  expect_equal(own_groups$pair_kappa, 1)
  expect_error(compare_codings(list(a = consensus, b = model), same_domains = NA), "same_domains")
})

test_that("identical codings agree perfectly", {
  bank <- example_item_bank("depression")
  agreement <- compare_codings(list(first = bank, copy = bank))

  expect_equal(agreement$link_kappa, 1)
  expect_equal(agreement$pair_kappa, 1)
  expect_equal(agreement$share_identical, 1)
  expect_equal(agreement$n_items, length(unique(paste(bank$scale, bank$item_id))))
})

test_that("only items in both codings are compared", {
  rater_a <- make_coding(c("x", "x", "y", "z", "w"))
  rater_b <- make_coding(c("x", "y", "y", "z"))
  agreement <- compare_codings(list(rater_a = rater_a, rater_b = rater_b))

  expect_equal(agreement$n_items, 4)
  # Item 5 and its domain w are left out, so the result is the one above.
  expect_equal(agreement$link_kappa, (10 / 12 - 5 / 9) / (1 - 5 / 9))
})

test_that("reference compares every other coding with one coding only", {
  consensus <- make_coding(c("x", "x", "y", "z"))
  codings <- list(
    consensus = consensus,
    rater_a = make_coding(c("x", "y", "y", "z")),
    rater_b = make_coding(c("x", "x", "y", "y"))
  )

  every_pair <- compare_codings(codings)
  expect_equal(nrow(every_pair), 3)
  expect_equal(every_pair$coding_a, c("consensus", "consensus", "rater_a"))
  expect_equal(every_pair$coding_b, c("rater_a", "rater_b", "rater_b"))

  with_consensus <- compare_codings(codings, reference = "consensus")
  expect_equal(nrow(with_consensus), 2)
  expect_true(all(with_consensus$coding_a == "consensus"))
  expect_equal(with_consensus[, -(1:2)], every_pair[1:2, -(1:2)])
})

test_that("wrong inputs stop with a message that says what is wrong", {
  bank <- example_item_bank("depression")
  expect_error(compare_codings(bank), "named list of at least two")
  expect_error(compare_codings(list(only = bank)), "named list of at least two")
  expect_error(compare_codings(list(bank, bank)), "named list of at least two")
  expect_error(compare_codings(list(a = bank, b = bank), reference = "c"), "`reference`")
  other_items <- make_coding(c("x", "y"), item_ids = c("q1", "q2"))
  expect_error(compare_codings(list(a = bank, b = other_items)), "fewer than two items")
})
