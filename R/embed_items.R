# embed_items() makes the embeddings that check_embedding() needs, and
# embed_labels() those of the names of the constructs, which
# label_content_pairs() needs in addition.
#
# It is the one step of the package that is not R: sentence-embedding models
# are Python libraries. The step is wrapped so that the user stays in R. The
# package reticulate starts Python and installs the library
# sentence-transformers into an environment of its own on first use.
#
# Fork: reticulate and sentence-transformers, called directly. The alternative
# is the R package `text`, which hides Python in the same way but brings many
# more R packages and a conda installation with it. reticulate is only
# suggested, not imported: everything else in the package works without it,
# and check_embedding() takes embeddings made with any tool.

#' Turn the wording of the items into embeddings
#'
#' Runs a sentence-embedding model on the `item_text` of every item and
#' returns one vector per item, ready for [check_embedding()]. Two items whose
#' wording is close in meaning get vectors that point in a similar direction.
#'
#' The model runs on your computer. The wording is not sent anywhere, which
#' matters for instruments under copyright. The first call downloads the
#' Python library sentence-transformers and the model (several hundred
#' megabytes) and takes a few minutes; later calls use the stored copies.
#' This needs the R package reticulate (version 1.41 or later), which sets up
#' Python by itself.
#'
#' Embed the original wording of the items, not a short label written by the
#' person who coded them: a label already carries the coder's reading of the
#' item. The example banks of this package hold such labels, so they show how
#' the function is used but are no test of their coding.
#'
#' Computing the embeddings is the slow step, and the same model gives the
#' same vectors every time. Save the result with [saveRDS()] and read it back
#' with [readRDS()] instead of computing it again.
#'
#' @section If R crashes on Linux:
#' On one Linux machine (R from conda, linked to OpenBLAS) R crashed inside
#' the default model, because PyTorch picked up R's copy of the linear algebra
#' library instead of its own. Running this line in a new R session, before
#' the first call of `embed_items()`, made PyTorch use its own copy:
#' `reticulate::py_run_string("import os, sys;
#' sys.setdlopenflags(os.RTLD_NOW | os.RTLD_DEEPBIND)")`.
#'
#' @param bank An item bank whose `item_text` holds the wording of the items,
#'   see [as_item_bank()]. Item ids must be unique across scales. Items
#'   without `item_text` are left out, with a message.
#' @param model The name of a sentence-transformers model on
#'   <https://huggingface.co>. The default is a widely used general-purpose
#'   model for English. For wording in several languages use a multilingual
#'   model such as
#'   `"sentence-transformers/paraphrase-multilingual-mpnet-base-v2"`, which
#'   places the languages in one space.
#'
#' @return A numeric matrix with one row per item and one column per
#'   dimension of the embedding. The row names are the item ids, and every
#'   vector has length 1. The attribute `model` holds the name of the model.
#'
#' @references
#' Reimers, N., & Gurevych, I. (2019). Sentence-BERT: Sentence embeddings
#' using Siamese BERT-networks. *Proceedings of EMNLP-IJCNLP 2019*, 3980-3990.
#' \doi{10.18653/v1/D19-1410}
#'
#' @seealso [check_embedding()] for what the embeddings are used for,
#'   [embed_labels()] for the embeddings of the names of the constructs.
#'
#' @examples
#' \dontrun{
#' # Needs reticulate and, on the first call, a download of the model.
#' bank <- example_item_bank("depression")
#' embeddings <- embed_items(bank)
#' saveRDS(embeddings, "depression_embeddings.rds")
#'
#' check <- check_embedding(bank, embeddings)
#' check$overview
#' }
#' @export
embed_items <- function(bank, model = "sentence-transformers/all-mpnet-base-v2") {
  bank <- prepare_bank(bank)
  check_item_ids_unique_across_scales(bank)
  check_model_name(model)

  items <- select_items_with_text(bank)
  embeddings <- embed_text(items$item_text, model = model)

  rownames(embeddings) <- items$item_id
  attr(embeddings, "model") <- model
  embeddings
}


#' Turn the labels of the scales into embeddings
#'
#' Runs a sentence-embedding model on the label of every scale: its
#' `construct`, the name a scale gives to what it measures.
#' [label_content_pairs()] sets the similarity of these labels beside the
#' similarity of the items. Use the same model as for the items, so that both
#' similarities are measured in the same way.
#'
#' Like [embed_items()], this runs on your computer, needs the R package
#' reticulate (version 1.41 or later) and downloads the model on first use.
#'
#' @param bank An item bank with a `construct` for every scale, see
#'   [as_item_bank()].
#' @inheritParams embed_items
#'
#' @return A numeric matrix with one row per construct, each once and in the
#'   order of the bank, and one column per dimension of the embedding. The
#'   row names are the constructs, and every vector has length 1. The
#'   attribute `model` holds the name of the model.
#'
#' @seealso [embed_items()], [label_content_pairs()].
#'
#' @examples
#' \dontrun{
#' # Needs reticulate and, on the first call, a download of the model.
#' bank <- example_item_bank("wellbeing")
#' embeddings <- embed_items(bank)
#' label_embeddings <- embed_labels(bank)
#'
#' pairs <- label_content_pairs(bank, embeddings, label_embeddings)
#' plot_label_against_content(pairs)
#' }
#' @export
embed_labels <- function(bank, model = "sentence-transformers/all-mpnet-base-v2") {
  bank <- prepare_bank(bank)
  check_model_name(model)

  labels <- unique(as.character(bank$construct))
  labels <- labels[!is.na(labels) & trimws(labels) != ""]
  if (length(labels) == 0) {
    stop(
      "No scale of `bank` has a `construct`. embed_labels() embeds the names of the constructs.",
      call. = FALSE
    )
  }
  embeddings <- embed_text(labels, model = model)

  rownames(embeddings) <- labels
  attr(embeddings, "model") <- model
  embeddings
}


# ---- internal helpers --------------------------------------------------------

#' Stop if `model` is not the name of one model
#'
#' @param model What the user passed as `model`.
#' @return `NULL`, invisibly. Called for its error.
#' @noRd
check_model_name <- function(model) {
  if (!is.character(model) || length(model) != 1 || is.na(model)) {
    stop("`model` must be the name of one model.", call. = FALSE)
  }
  invisible(NULL)
}


#' List the items of a bank that have wording
#'
#' @param bank A prepared item bank.
#' @return A tibble with one row per item that has `item_text`: `item_id` and
#'   `item_text`, in the order of the bank.
#' @noRd
select_items_with_text <- function(bank) {
  items <- bank[!duplicated(as.character(bank$item_id)), c("item_id", "item_text")]
  items$item_id <- as.character(items$item_id)

  has_text <- !is.na(items$item_text) & trimws(items$item_text) != ""
  if (!any(has_text)) {
    stop(
      "No item of `bank` has `item_text`. embed_items() needs the wording of the items.",
      call. = FALSE
    )
  }
  if (any(!has_text)) {
    message(
      sum(!has_text), " of ", nrow(items),
      " items have no `item_text` and get no embedding."
    )
  }
  items[has_text, ]
}


#' Run a sentence-embedding model on a character vector
#'
#' The only function of the package that calls Python. It is kept apart from
#' embed_items() so that everything around it can be tested without Python.
#'
#' @param text A character vector without missing values.
#' @param model The name of a sentence-transformers model.
#' @return A numeric matrix with one row per element of `text`. Every row has
#'   length 1.
#' @noRd
embed_text <- function(text, model) {
  if (!requireNamespace("reticulate", quietly = TRUE)) {
    stop(
      "Computing embeddings needs the package reticulate. ",
      "Install it with install.packages(\"reticulate\").",
      call. = FALSE
    )
  }
  # py_require() came with reticulate 1.41. It declares which Python library
  # is needed, and reticulate then builds a Python environment that has it.
  # Without it the user would have to install Python and the library by hand.
  if (utils::packageVersion("reticulate") < "1.41.0") {
    stop(
      "Computing embeddings needs reticulate 1.41 or later. ",
      "Update it with install.packages(\"reticulate\").",
      call. = FALSE
    )
  }
  reticulate::py_require("sentence-transformers")
  sentence_transformers <- reticulate::import("sentence_transformers")
  encoder <- sentence_transformers$SentenceTransformer(model)

  # as.list() makes Python receive a list of texts also for a single text.
  # A bare string would come back as one vector instead of a matrix with one
  # row. The vectors are scaled to length 1, so the cosine of two items is
  # their inner product.
  embeddings <- encoder$encode(as.list(unname(text)), normalize_embeddings = TRUE)
  embeddings <- as.matrix(embeddings)
  storage.mode(embeddings) <- "double"

  if (nrow(embeddings) != length(text)) {
    stop(
      "The model returned ", nrow(embeddings), " vectors for ", length(text), " texts.",
      call. = FALSE
    )
  }
  embeddings
}
