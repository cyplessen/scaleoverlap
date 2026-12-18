# Label similarity against content similarity, after Wulff and Mata (2025).
#
# Two scales can carry similar labels and differ in content (a jingle), or
# carry different labels and be alike in content (a jangle). Both are found by
# setting two similarities side by side for every pair of scales: how similar
# the labels of the two scales are, and how similar their items are. Both
# come from the same embedding model, so they are measured in the same way.
# No coding is needed for this.
#
# The label of a scale is the construct it names for itself (the column
# `construct` of the item bank).
#
# Fork: the label is the construct, as in Wulff and Mata (2025). The
# alternative is the full name of the scale, which also carries the names of
# authors and words such as "Inventory".
#
# The functions in this file and in plot_label_against_content.R were written
# for the figures of two papers and are kept in step with them.

#' Compare the labels of scales with the content of their items
#'
#' For every pair of scales: how similar are the two labels, and how similar
#' is the wording of the items? A pair with similar labels and dissimilar
#' content is a candidate for a jingle (one name for different things), a
#' pair with dissimilar labels and similar content a candidate for a jangle
#' (different names for one thing). The approach follows Wulff and Mata
#' (2025). It uses the wording only and needs no coding of the items.
#'
#' The label of a scale is its `construct`. The content of a scale is the
#' mean of the embeddings of its items, each scaled to length 1 first, so
#' that every item counts the same. Both similarities are cosines.
#'
#' The content similarity here is not the `mean_cosine` of
#' [check_embedding()]: that one is the mean over all pairs of items of two
#' scales, this one the cosine of the two mean vectors. The mean vector is
#' used because the figure follows Wulff and Mata. [check_embedding()] gives
#' the same number as `cosine_of_means` in its table `scale_pairs`.
#'
#' @param bank An item bank with at least two scales and a `construct` for
#'   every scale, see [as_item_bank()]. Item ids must be unique across scales.
#' @param embeddings The embeddings of the items, see [embed_items()]. Items
#'   without an embedding are left out, and so is a scale none of whose items
#'   has one.
#' @param label_embeddings The embeddings of the labels: a numeric matrix
#'   with one row per construct, named with the constructs. Make it with
#'   [embed_labels()], with the same model as the embeddings of the items.
#'
#' @return A tibble with one row per pair of scales: `scale_a`, `scale_b`,
#'   `label_a`, `label_b`, `same_label`, `label_similarity` (1 for the same
#'   label) and `content_similarity`.
#'
#' @references
#' Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
#' taxonomic incommensurability in psychological measurement. *Nature Human
#' Behaviour, 9*(5), 944-954. \doi{10.1038/s41562-024-02089-y}
#'
#' @seealso [flag_jingle_jangle()] to mark the candidates,
#'   [plot_label_against_content()] to draw them.
#'
#' @examples
#' # Made-up embeddings in two dimensions, so that the example runs without a
#' # language model. Scales A and B share a label, but B asks about what C
#' # asks about.
#' raw <- data.frame(
#'   item_id = c("a1", "a2", "b1", "b2", "c1", "c2"),
#'   scale = c("A", "A", "B", "B", "C", "C"),
#'   construct = c("Mood", "Mood", "Mood", "Mood", "Sleep", "Sleep"),
#'   domain = c("sad", "sad", "sleep", "sleep", "sleep", "sleep")
#' )
#' bank <- as_item_bank(raw)
#' embeddings <- rbind(
#'   a1 = c(1, 0), a2 = c(1, 0.2), b1 = c(0.1, 1), b2 = c(0, 1),
#'   c1 = c(0, 1), c2 = c(0.2, 1)
#' )
#' label_embeddings <- rbind(Mood = c(1, 0), Sleep = c(0, 1))
#'
#' label_content_pairs(bank, embeddings, label_embeddings)
#' @export
label_content_pairs <- function(bank, embeddings, label_embeddings) {
  bank <- prepare_bank(bank, min_scales = 2)
  check_item_ids_unique_across_scales(bank)
  embeddings <- prepare_embeddings(embeddings)
  label_embeddings <- prepare_embeddings(label_embeddings)

  scale_vectors <- compute_scale_vectors(embeddings, bank)
  scales <- rownames(scale_vectors)
  if (length(scales) < 2) {
    stop(
      "Fewer than two scales have items with an embedding. ",
      "Check that the row names of `embeddings` are the item ids of `bank`.",
      call. = FALSE
    )
  }

  # as_item_bank() guarantees one construct per scale, so the first row of a
  # scale is enough.
  label_of_scale <- stats::setNames(
    bank$construct[match(scales, as.character(bank$scale))],
    scales
  )
  if (anyNA(label_of_scale)) {
    stop(
      "Every scale needs a `construct`, which serves as its label. Missing for: ",
      paste(scales[is.na(label_of_scale)], collapse = ", "), ".",
      call. = FALSE
    )
  }

  pairs <- build_label_content_pairs(scale_vectors, label_embeddings, label_of_scale)
  dplyr::as_tibble(pairs)
}


#' Mark the pairs of scales whose labels and content disagree
#'
#' A jingle candidate has similar labels and dissimilar content. A jangle
#' candidate has dissimilar labels and similar content. They are candidates:
#' whether two scales really measure different things under one name is
#' settled by reading their items, not by this rule.
#'
#' Without cut points a pair counts as similar in the top third of the pairs
#' and as dissimilar in the bottom third. The cut points are a convention and
#' not a test. Wulff and Mata (2025) use the 80th and the 99th percentile of
#' more than 100,000 pairs; with the few dozen pairs of one item bank the
#' 99th percentile is a single pair, so their numbers cannot be carried over.
#' Set the cut points by hand when thirds make no sense, for example when
#' most scales carry the same label: then "similar" is the same label.
#'
#' @param pairs A data frame with one row per pair of scales, see
#'   [label_content_pairs()].
#' @param label_cuts,content_cuts Named vectors with `lower` and `upper`. A
#'   pair is similar at or above `upper` and dissimilar at or below `lower`.
#'   `lower` has to be smaller than `upper`, so that no pair can be both.
#'   `NULL` uses thirds of the pairs, see [find_tertile_cuts()].
#' @param label_column,content_column Names of the two similarity columns.
#'   Any measure of how close two scales are in content can be used, for
#'   example the Jaccard index of [jaccard_pairs()].
#'
#' @return `pairs` with the factor `candidate`: "Jingle candidate", "Jangle
#'   candidate" or "Neither".
#'
#' @examples
#' pairs <- data.frame(
#'   label_similarity = c(0.9, 0.1, 0.5),
#'   content_similarity = c(0.2, 0.8, 0.5)
#' )
#' flag_jingle_jangle(
#'   pairs,
#'   label_cuts = c(lower = 0.3, upper = 0.7),
#'   content_cuts = c(lower = 0.3, upper = 0.7)
#' )
#' @export
flag_jingle_jangle <- function(pairs,
                               label_cuts = NULL,
                               content_cuts = NULL,
                               label_column = "label_similarity",
                               content_column = "content_similarity") {
  if (!is.data.frame(pairs)) {
    stop("`pairs` must be a data frame with one row per pair of scales.", call. = FALSE)
  }
  missing_columns <- setdiff(c(label_column, content_column), names(pairs))
  if (length(missing_columns) > 0) {
    stop(
      "Column(s) not found in `pairs`: ",
      paste0("`", missing_columns, "`", collapse = ", "), ".",
      call. = FALSE
    )
  }
  label_similarity <- pairs[[label_column]]
  content_similarity <- pairs[[content_column]]
  if (is.null(label_cuts)) {
    label_cuts <- find_tertile_cuts(label_similarity)
  }
  if (is.null(content_cuts)) {
    content_cuts <- find_tertile_cuts(content_similarity)
  }
  check_cuts(label_cuts, content_cuts)

  is_jingle <- label_similarity >= label_cuts[["upper"]] & content_similarity <= content_cuts[["lower"]]
  is_jangle <- label_similarity <= label_cuts[["lower"]] & content_similarity >= content_cuts[["upper"]]

  candidate <- rep("Neither", nrow(pairs))
  candidate[is_jingle] <- "Jingle candidate"
  candidate[is_jangle] <- "Jangle candidate"
  pairs$candidate <- factor(
    candidate,
    levels = c("Jingle candidate", "Jangle candidate", "Neither")
  )
  pairs
}


#' Find the cut points that split the pairs of scales into thirds
#'
#' [flag_jingle_jangle()] and [flag_coding_wording_disagreement()] call a
#' pair of scales high on a measure in the top third of the pairs and low in
#' the bottom third, unless they are given other cut points. This function
#' returns those cut points, so that they can be reported, or changed and
#' passed on.
#'
#' Fork: thirds. The alternatives are other quantiles, or the cosine values
#' of Wulff and Mata (2025), which belong to their model and their pool of
#' scales.
#'
#' @param values Numeric vector with one value per pair of scales, for
#'   example a column of [label_content_pairs()] or of the table
#'   `scale_pairs` of [check_embedding()].
#'
#' @return A named vector: `lower` (a third of the values lie at or below it)
#'   and `upper` (a third lie at or above it).
#'
#' @examples
#' find_tertile_cuts(c(0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7))
#' @export
find_tertile_cuts <- function(values) {
  cuts <- stats::quantile(values, probs = c(1 / 3, 2 / 3), names = FALSE)
  c(lower = cuts[1], upper = cuts[2])
}


# ---- internal helpers --------------------------------------------------------

#' Represent every scale by the mean vector of its items
#'
#' This is how Wulff and Mata (2025) turn item vectors into a vector for a
#' scale.
#'
#' Fork: every item vector is scaled to length 1 first, so that every item
#' counts the same. The alternative is to average the vectors as they come.
#'
#' Fork: the mean item vector is one of several ways to compare two scales.
#' The alternatives are the mean cosine over all pairs of their items and the
#' mean best match (both in check_embedding()).
#'
#' @param item_vectors Numeric matrix, one row per item; row names are item
#'   ids.
#' @param bank Data frame with the columns `item_id` and `scale`. Items
#'   without a vector are left out, and so is a scale none of whose items has
#'   a vector.
#' @return A matrix with one row per scale (row names are the scales, in the
#'   order of the bank) and one column per dimension.
#' @noRd
compute_scale_vectors <- function(item_vectors, bank) {
  items_of_bank <- unique(data.frame(
    item_id = as.character(bank$item_id),
    scale = as.character(bank$scale),
    stringsAsFactors = FALSE
  ))
  items_of_bank <- items_of_bank[items_of_bank$item_id %in% rownames(item_vectors), ]
  unit_vectors <- scale_rows_to_unit_length(item_vectors)

  scales <- unique(items_of_bank$scale)
  scale_vectors <- matrix(
    NA_real_,
    nrow = length(scales), ncol = ncol(item_vectors),
    dimnames = list(scales, colnames(item_vectors))
  )
  for (scale in scales) {
    items_of_scale <- items_of_bank$item_id[items_of_bank$scale == scale]
    scale_vectors[scale, ] <- colMeans(unit_vectors[items_of_scale, , drop = FALSE])
  }
  scale_vectors
}


#' Cosine similarity of every pair of rows
#'
#' @param vectors Numeric matrix, one row per vector, with row names.
#' @return A square matrix of cosines with the row names on both sides.
#' @noRd
compute_cosine_similarity <- function(vectors) {
  unit_vectors <- scale_rows_to_unit_length(vectors)
  tcrossprod(unit_vectors)
}


#' One row per pair of scales: how similar their labels and their content are
#'
#' @param scale_vectors Matrix from `compute_scale_vectors()`, one row per
#'   scale.
#' @param label_vectors Numeric matrix, one row per label; row names are the
#'   labels.
#' @param label_of_scale Named character vector: the names are the scales to
#'   compare, in the order wanted, and the values are their labels. Two
#'   scales can carry the same label.
#' @return A data frame with one row per pair of scales and the columns
#'   `scale_a`, `scale_b`, `label_a`, `label_b`, `same_label`,
#'   `label_similarity` and `content_similarity`.
#' @noRd
build_label_content_pairs <- function(scale_vectors, label_vectors, label_of_scale) {
  scales <- names(label_of_scale)
  scales_without_vector <- setdiff(scales, rownames(scale_vectors))
  labels_without_vector <- setdiff(unique(label_of_scale), rownames(label_vectors))
  if (length(scales_without_vector) > 0) {
    stop(
      "No item vectors for: ", paste(scales_without_vector, collapse = ", "), ".",
      call. = FALSE
    )
  }
  if (length(labels_without_vector) > 0) {
    stop(
      "No label vector for: ", paste(labels_without_vector, collapse = ", "), ".",
      call. = FALSE
    )
  }

  content_similarity <- compute_cosine_similarity(scale_vectors)
  label_similarity <- compute_cosine_similarity(label_vectors)

  # Every pair once: the first scale comes before the second in the order
  # given.
  pair_positions <- utils::combn(length(scales), 2)
  scale_a <- scales[pair_positions[1, ]]
  scale_b <- scales[pair_positions[2, ]]
  label_a <- unname(label_of_scale[scale_a])
  label_b <- unname(label_of_scale[scale_b])

  pairs <- data.frame(
    scale_a = scale_a,
    scale_b = scale_b,
    label_a = label_a,
    label_b = label_b,
    same_label = label_a == label_b,
    label_similarity = label_similarity[cbind(label_a, label_b)],
    content_similarity = content_similarity[cbind(scale_a, scale_b)],
    stringsAsFactors = FALSE
  )
  # The cosine of a vector with itself can come out as 0.9999999. It is set
  # to 1, so that "the same label" can serve as a cut point.
  pairs$label_similarity[pairs$same_label] <- 1
  pairs
}


#' Stop if the cut points cannot separate similar from dissimilar
#'
#' @param label_cuts,content_cuts Named vectors with `lower` and `upper`.
#' @return `NULL`, invisibly. Called for its error.
#' @noRd
check_cuts <- function(label_cuts, content_cuts) {
  has_both_names <- function(cuts) {
    is.numeric(cuts) && all(c("lower", "upper") %in% names(cuts))
  }
  if (!has_both_names(label_cuts) || !has_both_names(content_cuts)) {
    stop(
      "`label_cuts` and `content_cuts` must be numeric vectors named `lower` and `upper`.",
      call. = FALSE
    )
  }
  if (label_cuts[["lower"]] >= label_cuts[["upper"]] ||
        content_cuts[["lower"]] >= content_cuts[["upper"]]) {
    stop(
      "The lower cut has to be smaller than the upper cut, for the labels and ",
      "for the content. Thirds of the pairs give no such cuts when many pairs ",
      "have the same similarity; set the cuts by hand then.",
      call. = FALSE
    )
  }
  invisible(NULL)
}
