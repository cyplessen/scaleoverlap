# embed_items() calls a language model through Python. The tests replace that
# one call (embed_text()) with a made-up model, so that everything around it
# is tested without Python. The last test runs the real model and is skipped
# unless it is asked for.

make_bank_with_text <- function() {
  raw <- data.frame(
    item_id = c("a1", "a2", "b1", "b2"),
    scale = c("A", "A", "B", "B"),
    item_text = c("I feel sad", "I sleep badly", "I feel sad", NA),
    domain = c("sad", "sleep; fatigue", "sad", "sleep"),
    stringsAsFactors = FALSE
  )
  as_item_bank(raw)
}

# A made-up model: the first dimension is the number of characters of the
# text, the second is always 1. Equal texts get equal vectors.
embed_text_made_up <- function(text, model) {
  cbind(nchar(text), 1)
}

test_that("every item with wording is embedded once, in the order of the bank", {
  items <- suppressMessages(select_items_with_text(make_bank_with_text()))
  # a2 has two rows in the bank (two domains) but is one item.
  expect_equal(items$item_id, c("a1", "a2", "b1"))
  expect_equal(items$item_text, c("I feel sad", "I sleep badly", "I feel sad"))
})

test_that("items without wording are left out with a message", {
  expect_message(
    select_items_with_text(make_bank_with_text()),
    "1 of 4 items have no `item_text`"
  )
})

test_that("a bank without any wording is refused", {
  bank <- make_toy_bank()
  expect_error(embed_items(bank), "needs the wording")
})

test_that("embed_items() returns a matrix named with the item ids", {
  local_mocked_bindings(embed_text = embed_text_made_up)
  embeddings <- suppressMessages(embed_items(make_bank_with_text(), model = "made-up model"))

  expect_true(is.matrix(embeddings))
  expect_equal(rownames(embeddings), c("a1", "a2", "b1"))
  expect_equal(unname(embeddings[, 1]), c(10, 13, 10))
  expect_equal(attr(embeddings, "model"), "made-up model")
})

test_that("the result of embed_items() goes straight into check_embedding()", {
  local_mocked_bindings(embed_text = embed_text_made_up)
  bank <- make_bank_with_text()
  embeddings <- suppressMessages(embed_items(bank))
  check <- suppressMessages(check_embedding(bank, embeddings))

  expect_equal(check$items_without_embedding, "b2")
  # a1 and b1 have the same wording and the same domain; a2 differs.
  expect_equal(check$overview$auc_domain, 1)
})

test_that("item ids shared by two scales are refused before the model runs", {
  raw <- data.frame(
    item_id = c("item_1", "item_1"),
    scale = c("A", "B"),
    item_text = c("I feel sad", "I feel low"),
    domain = c("sad", "sad"),
    stringsAsFactors = FALSE
  )
  expect_error(embed_items(as_item_bank(raw)), "unique across scales")
})

test_that("the name of the model must be one string", {
  expect_error(embed_items(make_bank_with_text(), model = c("a", "b")), "one model")
})

test_that("the real model places similar wording closer than different wording", {
  # Downloads a Python environment and a model of several hundred megabytes,
  # so it runs only when asked for:
  # Sys.setenv(SCALEOVERLAP_TEST_MODEL = "true")
  skip_if_not(
    identical(Sys.getenv("SCALEOVERLAP_TEST_MODEL"), "true"),
    "Set SCALEOVERLAP_TEST_MODEL=true to run the embedding model."
  )
  skip_if_not_installed("reticulate", minimum_version = "1.41.0")

  raw <- data.frame(
    item_id = c("a1", "a2", "b1"),
    scale = c("A", "A", "B"),
    item_text = c("I feel sad", "I have trouble falling asleep", "I am unhappy"),
    domain = c("sad", "sleep", "sad"),
    stringsAsFactors = FALSE
  )
  embeddings <- embed_items(as_item_bank(raw))

  expect_equal(nrow(embeddings), 3)
  expect_equal(unname(rowSums(embeddings^2)), c(1, 1, 1), tolerance = 1e-5)
  cosine <- embeddings %*% t(embeddings)
  expect_gt(cosine["a1", "b1"], cosine["a2", "b1"])

  # A single item comes back as a matrix with one row, not as a vector.
  one_item <- embed_items(as_item_bank(raw[1, ]))
  expect_equal(dim(one_item), c(1, ncol(embeddings)))
})
