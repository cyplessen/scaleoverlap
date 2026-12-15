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

test_that("read_item_bank() reports a missing file", {
  expect_error(read_item_bank("does_not_exist.csv"), "not found")
})
