test_that("as_item_bank() returns the standard columns and one row per link", {
  bank <- make_toy_bank()

  expect_named(bank, c("item_id", "scale", "construct", "domain", "direct", "item_text"))
  # Six items, one of them (b2) with two domains.
  expect_equal(nrow(bank), 7)
  expect_s3_class(bank$scale, "factor")
  expect_equal(levels(bank$scale), c("A", "B", "C"))
})

test_that("items with one domain are direct, compound items are indirect", {
  bank <- make_toy_bank()

  expect_true(all(bank$direct[bank$item_id != "b2"]))
  expect_false(any(bank$direct[bank$item_id == "b2"]))
})

test_that("an explicit direct column wins over the rule, empty cells use the rule", {
  raw <- data.frame(
    item_id = c("a1", "a2", "a3"),
    scale = "A",
    domain = c("sad", "sleep", "fatigue; energy"),
    direct = c("no", NA, "yes"),
    stringsAsFactors = FALSE
  )
  bank <- as_item_bank(raw)

  expect_equal(bank$direct[bank$item_id == "a1"], FALSE)
  expect_equal(bank$direct[bank$item_id == "a2"], TRUE)
  expect_equal(bank$direct[bank$item_id == "a3"], c(TRUE, TRUE))
})

test_that("repeated rows and separated cells give the same bank", {
  with_separator <- data.frame(
    item_id = "a1", scale = "A", domain = "sad; guilt",
    stringsAsFactors = FALSE
  )
  with_rows <- data.frame(
    item_id = c("a1", "a1"), scale = "A", domain = c("sad", "guilt"),
    stringsAsFactors = FALSE
  )

  expect_equal(as_item_bank(with_separator), as_item_bank(with_rows))
})

test_that("custom column names are mapped", {
  raw <- data.frame(
    id = c("x1", "y1"),
    origin = c("X", "Y"),
    symptom = c("sad", "sad"),
    direct_measure = c(TRUE, FALSE),
    content = c("I feel sad", "Low mood"),
    stringsAsFactors = FALSE
  )
  bank <- as_item_bank(
    raw,
    item_id = "id", scale = "origin", domain = "symptom",
    direct = "direct_measure", item_text = "content"
  )

  expect_equal(as.character(bank$scale), c("X", "Y"))
  expect_equal(bank$direct, c(TRUE, FALSE))
  expect_equal(bank$item_text, c("I feel sad", "Low mood"))
})

test_that("whitespace does not create extra domains", {
  raw <- data.frame(
    item_id = c("a1", "b1"), scale = c("A", "B"),
    domain = c("Sad mood", " Sad mood "),
    stringsAsFactors = FALSE
  )
  bank <- as_item_bank(raw)

  expect_equal(unique(bank$domain), "Sad mood")
})

test_that("duplicated links are counted once", {
  raw <- data.frame(
    item_id = c("a1", "a1"), scale = "A", domain = c("sad", "sad"),
    stringsAsFactors = FALSE
  )

  expect_equal(nrow(as_item_bank(raw)), 1)
})

test_that("bad input gives a clear error", {
  raw <- data.frame(item_id = "a1", scale = "A", domain = "sad", stringsAsFactors = FALSE)

  expect_error(as_item_bank("not a data frame"), "data frame")
  expect_error(as_item_bank(raw, domain = "symptom"), "symptom")
  expect_error(as_item_bank(raw, direct = "missing_column"), "missing_column")

  raw$direct <- "maybe"
  expect_error(as_item_bank(raw), "maybe")
})

test_that("rows without a domain are dropped with a warning", {
  raw <- data.frame(
    item_id = c("a1", "a2"), scale = "A", domain = c("sad", NA),
    stringsAsFactors = FALSE
  )

  expect_warning(bank <- as_item_bank(raw), "no domain")
  expect_equal(nrow(bank), 1)
})

test_that("a scale cannot belong to two constructs", {
  raw <- data.frame(
    item_id = c("a1", "a2"), scale = "A", domain = c("sad", "guilt"),
    construct = c("Depression", "Anxiety"),
    stringsAsFactors = FALSE
  )

  expect_error(as_item_bank(raw), "exactly one construct")
})

test_that("the template can be read as an item bank", {
  bank <- as_item_bank(item_bank_template())

  expect_equal(levels(bank$scale), c("Scale A", "Scale B"))
  # a_2 and b_1 have two domains each: 5 items, 7 links.
  expect_equal(nrow(bank), 7)
  # b_2 is marked direct in the template, the compound items are indirect.
  expect_true(bank$direct[bank$item_id == "b_2"])
  expect_false(any(bank$direct[bank$item_id == "a_2"]))
})

test_that("the example banks load and have the documented size", {
  depression <- example_item_bank("depression")
  wellbeing <- example_item_bank("wellbeing")
  llm_pool <- example_item_bank("depression_llm")

  expect_equal(nlevels(depression$scale), 8)
  expect_equal(nlevels(wellbeing$scale), 8)
  expect_equal(nlevels(llm_pool$scale), 1)

  # Item counts of the published scales, as a guard against a lost row.
  items_per_scale <- tapply(depression$item_id, depression$scale, function(x) length(unique(x)))
  expect_equal(
    as.vector(items_per_scale[c("PHQ-9", "BDI", "HRSD", "CES-D", "IDS", "QIDS", "MADRS", "SDS")]),
    c(9, 21, 17, 20, 30, 16, 10, 20)
  )

  expect_true(all(is.na(depression$construct)))
  expect_false(anyNA(wellbeing$construct))
  expect_false(anyNA(depression$direct))
})

test_that("the depression update bank adds ten scales and leaves the eight others alone", {
  depression <- example_item_bank("depression")
  update <- example_item_bank("depression_update")

  # The self-report scales of psychotherapy trials that the bank did not hold
  # yet, in the order of Table 1 of Miguel et al. (2025).
  trial_scales <- c("BDI-I", "GDS", "EPDS", "SCL-90-D", "HADS-D", "IDAS-D", "BASIS-24-D")
  expect_equal(
    levels(update$scale),
    c(levels(depression$scale), "PROMIS", "MDRS-22", "GMDS", trial_scales)
  )

  # Item counts of the added instruments, as a guard against a lost row.
  items_per_scale <- tapply(update$item_id, update$scale, function(x) length(unique(x)))
  expect_equal(as.vector(items_per_scale[c("PROMIS", "MDRS-22", "GMDS")]), c(28, 22, 13))
  expect_equal(as.vector(items_per_scale[trial_scales]), c(21, 30, 10, 13, 7, 20, 6))

  # The two male-specific scales have a construct of their own.
  constructs <- unique(as.data.frame(update[, c("scale", "construct")]))
  expect_equal(
    constructs$construct,
    c(rep("Depression", 9), rep("Male-typical depression", 2), rep("Depression", 7))
  )

  # The eight shared scales are stored in both files. Their coding must be
  # the same in both, otherwise the two examples contradict each other.
  compared_columns <- c("item_id", "domain", "direct", "item_text")
  shared <- update[update$scale %in% levels(depression$scale), ]
  expect_equal(
    as.data.frame(shared[, compared_columns]),
    as.data.frame(depression[, compared_columns])
  )
  expect_equal(as.character(shared$scale), as.character(depression$scale))
})

test_that("the masculinity bank has the nine scales with their published item counts", {
  masculinity <- example_item_bank("masculinity")

  expect_equal(
    levels(masculinity$scale),
    c("CMNI-30", "MRNI-SF", "GRCS-SF", "GRDS", "PMB", "MSEN-25", "Man Box", "TMS-28", "GEM")
  )

  # Item counts of the instruments, as a guard against a lost row.
  items_per_scale <- tapply(masculinity$item_id, masculinity$scale, function(x) length(unique(x)))
  expect_equal(as.vector(items_per_scale), c(30, 21, 16, 10, 4, 25, 15, 28, 24))

  # Every scale names a construct of its own.
  constructs <- unique(as.data.frame(masculinity[, c("scale", "construct")]))
  expect_equal(nrow(constructs), 9)
  expect_equal(length(unique(constructs$construct)), 9)

  # The GEM Scale has seven equitable items, and the labels say so.
  gem <- masculinity[masculinity$scale == "GEM", ]
  expect_equal(sum(grepl("(equitable item)", gem$item_text, fixed = TRUE)), 7)

  # The CMNI-30 has ten subscales of three items. Nine subscales are one
  # domain each; in the Winning subscale one item is a domain of its own.
  cmni <- masculinity[masculinity$scale == "CMNI-30", ]
  expect_equal(cmni$item_id, paste0("cmni30_", 1:30))
  items_per_domain <- table(cmni$domain)
  expect_equal(length(items_per_domain), 11)
  expect_equal(items_per_domain[["Winning"]], 2)
  expect_equal(items_per_domain[["Getting his own way"]], 1)
  # Nine of its items are reverse-keyed, and the labels say so.
  expect_equal(sum(grepl("(reverse-keyed)", cmni$item_text, fixed = TRUE)), 9)
})

test_that("read_item_bank() reports a missing file", {
  expect_error(read_item_bank("does_not_exist.csv"), "not found")
})
