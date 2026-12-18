# The embedding check holds a coding against a measure that is not a judgement.
#
# Coding items to content domains is a judgement. A sentence-embedding model
# turns the wording of every item into a vector (its embedding), and two items
# are similar in meaning when their vectors point the same way (cosine
# similarity). The model knows neither the scales nor the coding. If the
# coding follows the meaning of the items, two items coded to the same domain
# are, on average, more similar than two items coded to different domains.
# The approach follows Wulff and Mata (2025).
#
# The unit of the check is a pair of items from two different scales.
#
# Fork: pairs of items within one scale are left out. Overlap is about content
# shared between scales, and the items of one scale share their format, their
# sentence frame and their author, which makes them similar for reasons other
# than content. The alternative, all pairs of items, would mix the two.
#
# Fork: no standard error is given for an AUC. Every item is in many pairs, so
# the pairs are not independent and a standard error computed as if they were
# would be far too small. Instead the AUC is computed again without each scale
# in turn, which shows whether the result hangs on one scale. The alternative
# is a permutation test over items.

#' Check a coding against the semantic similarity of the item wording
#'
#' Coding items to content domains is a judgement. This function holds the
#' coding against a measure that is not: the similarity of the item wording
#' as a sentence-embedding model sees it. If the coding follows the meaning of
#' the items, two items coded to the same domain are more similar than two
#' items coded to different domains. The approach follows Wulff and Mata
#' (2025).
#'
#' The unit of the check is a pair of items from two different scales. Pairs
#' within one scale are left out, because the items of one scale share their
#' format and their author and are similar for that reason alone.
#'
#' How to read the result:
#'
#' * An AUC is the probability that a randomly drawn pair of items that share
#'   a code is more similar than a randomly drawn pair that does not. 0.5
#'   means the coding says nothing about similarity, 1 that every coded pair
#'   is more similar than every other pair.
#' * The pairs are not independent, because every item is in many pairs, so no
#'   standard error is given. `leave_one_scale_out` shows instead whether the
#'   AUC hangs on one scale.
#' * Two scales can be close in wording for reasons that have nothing to do
#'   with content: the same language, response format or sentence frame.
#'   `auc_within_scale_pairs` removes such differences: a pair of items in the
#'   same domain is compared only with the other pairs of items of the same
#'   two scales.
#'
#' The check says whether a coding follows the wording. It cannot say that a
#' coding is right: two items can be worded alike and ask about different
#' things, and the reverse.
#'
#' @param bank An item bank with at least two scales, see [as_item_bank()].
#'   Item ids must be unique across scales, because they link the items to
#'   their embeddings.
#' @param embeddings A numeric matrix with one row per item and one column per
#'   dimension of the embedding. The row names are the item ids. Make it with
#'   [embed_items()] or with any other tool. Items of the bank without a row
#'   are left out of the check, with a message; rows that belong to no item of
#'   the bank are ignored.
#' @param theme_bank Optional. The same items coded to broader themes, as an
#'   item bank. A theme groups several domains, so two items that share a
#'   domain must also share a theme. With it, the check also says whether the
#'   themes follow the wording, and whether the domains carry meaning beyond
#'   the themes.
#' @param language Optional. The language of the wording of each item: a
#'   character vector named with the item ids. Only needed when the bank holds
#'   wording in more than one language.
#' @param same_language_only If `TRUE`, only pairs of items in the same
#'   language enter the check. Across languages similarities are lower
#'   throughout, which could hide or produce a pattern. Needs `language`.
#' @param min_pairs Domains with fewer pairs of items are left out of
#'   `domains`, because a mean of one or two pairs says little.
#'
#' @return A list of tibbles:
#' * `overview`: one row. `n_scales`, `n_items` and `n_item_pairs` say what
#'   the check covers. `auc_domain` compares the pairs in the same domain with
#'   all other pairs. `auc_theme` compares the pairs in the same theme with
#'   the pairs in different themes. `auc_domain_within_theme` compares, among
#'   the pairs in the same theme, those in the same domain with those in
#'   different domains. `auc_within_scale_pairs` is `auc_domain` computed
#'   within pairs of scales (see above). `auc_without_one_scale_min` and
#'   `auc_without_one_scale_max` are the range of `leave_one_scale_out`. The
#'   theme columns are `NA` without `theme_bank`.
#' * `similarity`: one row per level of the coding (same domain; same theme
#'   but different domain; different theme) with `n_pairs`, `mean_cosine` and
#'   `median_cosine`.
#' * `leave_one_scale_out`: one row per scale, with `auc_domain` computed
#'   without the pairs that involve the scale.
#' * `scale_pairs`: one row per pair of scales, with three summaries of how
#'   close the two scales are in wording, next to their Jaccard index
#'   (`jaccard`, and `jaccard_theme` with `theme_bank`). `mean_cosine` is the
#'   mean over all pairs of their items. `mean_best_match` is closer to the
#'   logic of content overlap: for every item of either scale the most similar
#'   item of the other scale is found, and these best similarities are
#'   averaged. `cosine_of_means` treats each scale as a whole: the item
#'   vectors of a scale are averaged, and the two mean vectors are compared.
#'   It is the scale similarity of Wulff and Mata (2025) and the
#'   `content_similarity` of [label_content_pairs()].
#' * `scale_level`: one row per level of the coding, with the Spearman
#'   correlation of the Jaccard index with `mean_best_match`
#'   (`cor_best_match`), with `mean_cosine` (`cor_mean_cosine`) and with
#'   `cosine_of_means` (`cor_cosine_of_means`) over the pairs of scales. Do
#'   scales that share more domains also have items that are closer in
#'   wording?
#' * `domains`: one row per domain, least similar first, with the mean cosine
#'   of the pairs of items inside the domain. A domain whose items are far
#'   apart in meaning is a candidate for a second look: it may hold two kinds
#'   of content.
#' * `item_pairs`: one row per pair of items, with `cosine`, `same_domain`,
#'   `same_theme`, `same_language` (when given) and `relation`. Every other
#'   table is computed from this one.
#' * `items_without_embedding`: the ids of the items that were left out.
#'
#' @references
#' Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
#' taxonomic incommensurability in psychological measurement. *Nature Human
#' Behaviour, 9*(5), 944-954. \doi{10.1038/s41562-024-02089-y}
#'
#' @seealso [embed_items()] to make the embeddings.
#'   [plot_overlap_against_wording()] to draw the Jaccard index of every pair
#'   of scales against the similarity of their wording. [label_content_pairs()]
#'   for a comparison of scales that needs the wording only and no coding.
#'
#' @examples
#' bank <- example_item_bank("depression")
#'
#' # Made-up embeddings, so that the example runs without a language model:
#' # every item is the direction of its first domain plus noise. With real
#' # wording, embed_items() makes the embeddings.
#' set.seed(1)
#' items <- bank[!duplicated(bank$item_id), ]
#' domains <- unique(bank$domain)
#' domain_directions <- matrix(rnorm(length(domains) * 20), ncol = 20)
#' rownames(domain_directions) <- domains
#' embeddings <- domain_directions[items$domain, ] +
#'   matrix(rnorm(nrow(items) * 20), ncol = 20)
#' rownames(embeddings) <- items$item_id
#'
#' check <- check_embedding(bank, embeddings)
#' check$overview
#' check$similarity
#' @export
check_embedding <- function(bank,
                            embeddings,
                            theme_bank = NULL,
                            language = NULL,
                            same_language_only = FALSE,
                            min_pairs = 3) {
  bank <- prepare_bank(bank, min_scales = 2)
  check_item_ids_unique_across_scales(bank)
  embeddings <- prepare_embeddings(embeddings)
  if (!is.null(theme_bank)) {
    theme_bank <- prepare_bank(theme_bank)
  }
  if (same_language_only && is.null(language)) {
    stop("`same_language_only = TRUE` needs `language`.", call. = FALSE)
  }

  # Fork: an item without an embedding is left out and the check carries on.
  # A bank often holds scales whose wording is not at hand, and a second model
  # may be run on the items of one language only. The alternative, an error,
  # would make both impossible. The message and `items_without_embedding` say
  # what was left out.
  bank_item_ids <- unique(as.character(bank$item_id))
  items_without_embedding <- setdiff(bank_item_ids, rownames(embeddings))
  if (length(items_without_embedding) > 0) {
    message(
      length(items_without_embedding), " of ", length(bank_item_ids),
      " items have no embedding and are left out of the check."
    )
  }

  item_pairs <- build_item_pairs(
    bank = bank,
    embeddings = embeddings,
    theme_bank = theme_bank,
    language = language
  )
  if (same_language_only) {
    item_pairs <- item_pairs[item_pairs$same_language, ]
    if (nrow(item_pairs) == 0) {
      stop("No pair of items from different scales is in the same language.", call. = FALSE)
    }
  }

  agreement <- summarise_agreement(item_pairs)
  leave_one_scale_out <- compute_auc_leaving_one_scale_out(item_pairs)
  within_scale_pairs <- compute_auc_within_scale_pairs(item_pairs)

  # Fork: the Jaccard index of two scales is computed from the whole bank,
  # also when some of their items have no embedding. The index is the result
  # of the coding and should not change because wording is missing. The
  # alternative is to compute it from the embedded items only.
  scale_pairs <- summarise_scale_pair_similarity(item_pairs, embeddings)
  scale_pairs$jaccard <- look_up_jaccard(scale_pairs, jaccard_pairs(bank))
  scale_level <- summarise_scale_level(scale_pairs$jaccard, scale_pairs, coding = "domain")
  if (!is.null(theme_bank)) {
    scale_pairs$jaccard_theme <- look_up_jaccard(scale_pairs, jaccard_pairs(theme_bank))
    scale_level <- rbind(
      scale_level,
      summarise_scale_level(scale_pairs$jaccard_theme, scale_pairs, coding = "theme")
    )
  }

  embedded_item_ids <- unique(c(item_pairs$item_a, item_pairs$item_b))
  overview <- dplyr::tibble(
    n_scales = length(unique(c(item_pairs$scale_a, item_pairs$scale_b))),
    n_items = length(embedded_item_ids),
    n_item_pairs = nrow(item_pairs),
    auc_domain = agreement$auc_domain,
    auc_theme = agreement$auc_theme,
    auc_domain_within_theme = agreement$auc_domain_within_theme,
    auc_within_scale_pairs = within_scale_pairs$auc,
    auc_without_one_scale_min = find_range_end(leave_one_scale_out$auc_domain, min),
    auc_without_one_scale_max = find_range_end(leave_one_scale_out$auc_domain, max)
  )

  list(
    overview = overview,
    similarity = summarise_similarity_by_relation(item_pairs),
    leave_one_scale_out = leave_one_scale_out,
    scale_pairs = scale_pairs,
    scale_level = scale_level,
    domains = summarise_domain_coherence(item_pairs, bank = bank, min_pairs = min_pairs),
    item_pairs = item_pairs,
    items_without_embedding = items_without_embedding
  )
}


# ---- internal helpers --------------------------------------------------------

#' Stop if two scales use the same item id
#'
#' The other functions of the package count items within scales, so two
#' scales may both call an item "item_1". Here the item id links an item to
#' its embedding and must point to one item only.
#'
#' @param bank A prepared item bank.
#' @return `NULL`, invisibly. Called for its error.
#' @noRd
check_item_ids_unique_across_scales <- function(bank) {
  items <- unique(bank[, c("scale", "item_id")])
  shared_ids <- unique(items$item_id[duplicated(items$item_id)])
  if (length(shared_ids) > 0) {
    stop(
      "Item ids must be unique across scales, because they link the items to ",
      "their embeddings. Used by more than one scale: ",
      paste(utils::head(shared_ids, 5), collapse = ", "),
      if (length(shared_ids) > 5) ", ..." else "", ".",
      call. = FALSE
    )
  }
  invisible(NULL)
}


#' Check the embeddings
#'
#' One clear error for the ways a matrix of embeddings can be unusable, so
#' that the check never returns numbers computed from a broken matrix.
#'
#' @param embeddings What the user passed as `embeddings`.
#' @return The matrix, unchanged.
#' @noRd
prepare_embeddings <- function(embeddings) {
  if (!is.matrix(embeddings) || !is.numeric(embeddings)) {
    stop(
      "`embeddings` must be a numeric matrix with one row per item. ",
      "Make one with embed_items().",
      call. = FALSE
    )
  }
  if (is.null(rownames(embeddings)) || anyDuplicated(rownames(embeddings)) > 0) {
    stop("The row names of `embeddings` must be the item ids, each once.", call. = FALSE)
  }
  if (anyNA(embeddings)) {
    stop("`embeddings` must not contain missing values.", call. = FALSE)
  }
  # A vector of zeros has no direction, so its cosine with any other vector is
  # 0 / 0.
  has_no_direction <- rowSums(embeddings^2) == 0
  if (any(has_no_direction)) {
    stop(
      "These rows of `embeddings` hold only zeros: ",
      paste(rownames(embeddings)[has_no_direction], collapse = ", "), ".",
      call. = FALSE
    )
  }
  embeddings
}


#' Probability that a value of one group is larger than a value of the other
#'
#' This is the area under the ROC curve (AUC). 0.5 means that the two groups
#' cannot be told apart, 1 that every value of the first group is larger than
#' every value of the second. Ties count half. It is computed from ranks, so
#' no package is needed.
#'
#' @param larger_group Numeric vector, the group expected to have the larger
#'   values.
#' @param smaller_group Numeric vector, the other group.
#' @return One number between 0 and 1, or `NA` when a group is empty.
#' @noRd
compute_auc <- function(larger_group, smaller_group) {
  n_larger <- length(larger_group)
  n_smaller <- length(smaller_group)
  if (n_larger == 0 || n_smaller == 0) {
    return(NA_real_)
  }
  ranks <- rank(c(larger_group, smaller_group))
  rank_sum_larger <- sum(ranks[seq_len(n_larger)])
  (rank_sum_larger - n_larger * (n_larger + 1) / 2) / (n_larger * n_smaller)
}


#' Find which pairs of items share at least one code
#'
#' An item can carry several codes (a compound item), so two items share a
#' code when their sets of codes overlap.
#'
#' @param bank An item bank: one row per link of an item to a code.
#' @param item_ids The ids of the items to compare.
#' @return A logical matrix with one row and one column per item of
#'   `item_ids`: do the two items share a code?
#' @noRd
find_shared_codes <- function(bank, item_ids) {
  links <- bank[as.character(bank$item_id) %in% item_ids, ]
  codes <- unique(as.character(links$domain))

  # One row per item, one column per code, 1 where the item carries the code.
  has_code <- matrix(
    0,
    nrow = length(item_ids),
    ncol = length(codes),
    dimnames = list(item_ids, codes)
  )
  row_index <- match(as.character(links$item_id), item_ids)
  column_index <- match(as.character(links$domain), codes)
  has_code[cbind(row_index, column_index)] <- 1

  # The product counts, for every pair of items, the codes both carry.
  n_shared_codes <- has_code %*% t(has_code)
  n_shared_codes > 0
}


#' Build the table of all pairs of items from different scales
#'
#' @param bank A prepared item bank, coded to domains.
#' @param embeddings A checked matrix of embeddings.
#' @param theme_bank A prepared item bank of the same items coded to themes,
#'   or `NULL`.
#' @param language A character vector named with the item ids, or `NULL`.
#' @return A tibble with one row per pair of items from different scales:
#'   `item_a`, `item_b`, `scale_a`, `scale_b` (the scale that comes first in
#'   the bank is always `scale_a`), `cosine`, `same_domain`, `same_theme` and
#'   `same_language` (when given) and `relation`, a factor that orders the
#'   levels of the coding from the closest to the farthest.
#' @noRd
build_item_pairs <- function(bank, embeddings, theme_bank = NULL, language = NULL) {
  # One row per item, sorted by scale in the order of the bank. Within every
  # pair the item of the earlier scale then comes first, as in jaccard_pairs().
  items <- bank[!duplicated(as.character(bank$item_id)), c("item_id", "scale")]
  items <- items[order(as.integer(items$scale)), ]
  items <- items[as.character(items$item_id) %in% rownames(embeddings), ]
  item_ids <- as.character(items$item_id)
  scale_of_item <- as.character(items$scale)
  if (length(unique(scale_of_item)) < 2) {
    stop(
      "Fewer than two scales have items with an embedding. ",
      "Check that the row names of `embeddings` are the item ids of `bank`.",
      call. = FALSE
    )
  }

  # Cosine similarity: the inner product of two vectors divided by their
  # lengths. The vectors are scaled to length 1 here, so the function does not
  # rely on the model having done so.
  vectors <- embeddings[item_ids, , drop = FALSE]
  vectors <- vectors / sqrt(rowSums(vectors^2))
  cosine_matrix <- vectors %*% t(vectors)

  # combn() lists every unordered pair of items once.
  pair_index <- t(utils::combn(length(item_ids), 2))
  item_pairs <- dplyr::tibble(
    item_a = item_ids[pair_index[, 1]],
    item_b = item_ids[pair_index[, 2]],
    scale_a = scale_of_item[pair_index[, 1]],
    scale_b = scale_of_item[pair_index[, 2]],
    cosine = cosine_matrix[pair_index],
    same_domain = find_shared_codes(bank, item_ids)[pair_index]
  )

  if (!is.null(theme_bank)) {
    items_without_theme <- setdiff(item_ids, as.character(theme_bank$item_id))
    if (length(items_without_theme) > 0) {
      stop(
        "`theme_bank` must hold every item of `bank`. Missing: ",
        paste(utils::head(items_without_theme, 5), collapse = ", "),
        if (length(items_without_theme) > 5) ", ..." else "", ".",
        call. = FALSE
      )
    }
    item_pairs$same_theme <- find_shared_codes(theme_bank, item_ids)[pair_index]
    # A theme groups domains. If two items share a domain but no theme, the
    # second bank is not a coarser version of the first, and the three levels
    # of `relation` would not be ordered.
    n_not_nested <- sum(item_pairs$same_domain & !item_pairs$same_theme)
    if (n_not_nested > 0) {
      stop(
        "`theme_bank` must be a coarser coding of `bank`: ", n_not_nested,
        " pair(s) of items share a domain but no theme.",
        call. = FALSE
      )
    }
  }

  if (!is.null(language)) {
    items_without_language <- item_ids[!item_ids %in% names(language) | is.na(language[item_ids])]
    if (length(items_without_language) > 0) {
      stop(
        "`language` must be named with the item ids and give a language for ",
        "every item that has an embedding. Missing: ",
        paste(utils::head(items_without_language, 5), collapse = ", "),
        if (length(items_without_language) > 5) ", ..." else "", ".",
        call. = FALSE
      )
    }
    item_pairs$same_language <- unname(
      language[item_pairs$item_a] == language[item_pairs$item_b]
    )
  }

  if (is.null(theme_bank)) {
    relation_levels <- c("Same domain", "Different domain")
    relation <- ifelse(item_pairs$same_domain, relation_levels[1], relation_levels[2])
  } else {
    relation_levels <- c("Same domain", "Same theme, different domain", "Different theme")
    relation <- ifelse(
      item_pairs$same_domain, relation_levels[1],
      ifelse(item_pairs$same_theme, relation_levels[2], relation_levels[3])
    )
  }
  item_pairs$relation <- factor(relation, levels = relation_levels)

  item_pairs[item_pairs$scale_a != item_pairs$scale_b, ]
}


#' Summarise the similarity of the pairs at each level of the coding
#'
#' @param item_pairs The tibble returned by `build_item_pairs()`.
#' @return A tibble with one row per level of `relation`: `relation`,
#'   `n_pairs`, `mean_cosine`, `median_cosine`. A level without pairs has `NA`
#'   in the last two columns.
#' @noRd
summarise_similarity_by_relation <- function(item_pairs) {
  summarise_one_relation <- function(relation) {
    cosine <- item_pairs$cosine[item_pairs$relation == relation]
    dplyr::tibble(
      relation = relation,
      n_pairs = length(cosine),
      mean_cosine = if (length(cosine) > 0) mean(cosine) else NA_real_,
      median_cosine = if (length(cosine) > 0) stats::median(cosine) else NA_real_
    )
  }
  do.call(rbind, lapply(levels(item_pairs$relation), summarise_one_relation))
}


#' Summarise how well similarity tells the coded pairs from the others
#'
#' Three comparisons, each as an AUC (see `compute_auc()`): pairs in the same
#' domain against all other pairs; pairs in the same theme against pairs in
#' different themes; and, among the pairs in the same theme, pairs in the same
#' domain against pairs in different domains. The third asks whether the fine
#' level of the coding carries meaning beyond the themes.
#'
#' @param item_pairs The tibble returned by `build_item_pairs()`.
#' @return A list with `auc_domain`, `auc_theme` and
#'   `auc_domain_within_theme`. The last two are `NA` when the pairs have no
#'   themes.
#' @noRd
summarise_agreement <- function(item_pairs) {
  cosine <- item_pairs$cosine
  auc_domain <- compute_auc(cosine[item_pairs$same_domain], cosine[!item_pairs$same_domain])
  if (!"same_theme" %in% names(item_pairs)) {
    return(list(
      auc_domain = auc_domain,
      auc_theme = NA_real_,
      auc_domain_within_theme = NA_real_
    ))
  }

  in_same_theme <- item_pairs$same_theme
  list(
    auc_domain = auc_domain,
    auc_theme = compute_auc(cosine[in_same_theme], cosine[!in_same_theme]),
    auc_domain_within_theme = compute_auc(
      cosine[in_same_theme & item_pairs$same_domain],
      cosine[in_same_theme & !item_pairs$same_domain]
    )
  )
}


#' Repeat the agreement of similarity and domains without one scale at a time
#'
#' @param item_pairs The tibble returned by `build_item_pairs()`.
#' @return A tibble with one row per scale: `scale_left_out` and `auc_domain`,
#'   the AUC of same domain against the rest among the pairs that do not
#'   involve the scale.
#' @noRd
compute_auc_leaving_one_scale_out <- function(item_pairs) {
  scales <- unique(c(item_pairs$scale_a, item_pairs$scale_b))
  compute_without <- function(scale) {
    remaining <- item_pairs[item_pairs$scale_a != scale & item_pairs$scale_b != scale, ]
    dplyr::tibble(
      scale_left_out = scale,
      auc_domain = summarise_agreement(remaining)$auc_domain
    )
  }
  do.call(rbind, lapply(scales, compute_without))
}


#' Smallest or largest value, `NA` when there is none
#'
#' `min()` and `max()` warn and return infinity when every value is missing,
#' which happens with two scales: leaving one out leaves no pair.
#'
#' @param values A numeric vector.
#' @param find_end `min` or `max`.
#' @return One number, or `NA`.
#' @noRd
find_range_end <- function(values, find_end) {
  values <- values[!is.na(values)]
  if (length(values) == 0) {
    return(NA_real_)
  }
  find_end(values)
}


#' Build an order-free key for a pair of scales
#'
#' Two tables can name the two scales of a pair in either order. The key is
#' the same for both orders.
#'
#' @param scale_a,scale_b Character vectors of the same length.
#' @return A character vector.
#' @noRd
build_scale_pair_key <- function(scale_a, scale_b) {
  scale_a <- as.character(scale_a)
  scale_b <- as.character(scale_b)
  paste(pmin(scale_a, scale_b), pmax(scale_a, scale_b), sep = " | ")
}


#' Compute the agreement of similarity and domains within pairs of scales
#'
#' A pair of items in the same domain is compared only with the other pairs
#' of items of the same two scales, and the comparisons of all pairs of scales
#' are pooled into one AUC.
#'
#' @param item_pairs The tibble returned by `build_item_pairs()`.
#' @return A list: `auc`, the share of all within-scale-pair comparisons in
#'   which the pair in the same domain is the more similar one (ties count
#'   half; `NA` when no pair of scales has both kinds of pairs);
#'   `n_scale_pairs`, the number of pairs of scales that have both kinds of
#'   pairs and enter the AUC; `n_scale_pairs_total`.
#' @noRd
compute_auc_within_scale_pairs <- function(item_pairs) {
  scale_pair <- build_scale_pair_key(item_pairs$scale_a, item_pairs$scale_b)
  count_one_scale_pair <- function(one_scale_pair) {
    of_pair <- item_pairs[scale_pair == one_scale_pair, ]
    cosine_same_domain <- of_pair$cosine[of_pair$same_domain]
    cosine_other <- of_pair$cosine[!of_pair$same_domain]
    n_comparisons <- length(cosine_same_domain) * length(cosine_other)
    auc <- compute_auc(cosine_same_domain, cosine_other)
    data.frame(
      n_comparisons = n_comparisons,
      n_won = if (n_comparisons > 0) auc * n_comparisons else 0
    )
  }
  counts <- do.call(rbind, lapply(unique(scale_pair), count_one_scale_pair))
  n_comparisons <- sum(counts$n_comparisons)

  list(
    auc = if (n_comparisons > 0) sum(counts$n_won) / n_comparisons else NA_real_,
    n_scale_pairs = sum(counts$n_comparisons > 0),
    n_scale_pairs_total = nrow(counts)
  )
}


#' Scale every row of a matrix to length 1
#'
#' With rows of length 1 the cosine of two rows is their inner product, and
#' every item counts the same when item vectors are averaged.
#'
#' @param vectors Numeric matrix, one row per vector.
#' @return The matrix with every row divided by its length.
#' @noRd
scale_rows_to_unit_length <- function(vectors) {
  vectors / sqrt(rowSums(vectors^2))
}


#' Cosine of the mean vectors of two sets of items
#'
#' Each scale is reduced to one vector, the mean of its item vectors, and the
#' two mean vectors are compared. This is how Wulff and Mata (2025) compare
#' two scales.
#'
#' @param unit_vectors_a,unit_vectors_b Numeric matrices with one row per
#'   item of the first and of the second scale, every row of length 1, so
#'   that every item counts the same in the mean.
#' @return One number. `NA` when a mean vector has length 0 (the items of a
#'   scale point in opposite directions and cancel out), because a vector
#'   without length has no direction.
#' @noRd
compute_cosine_of_means <- function(unit_vectors_a, unit_vectors_b) {
  mean_vector_a <- colMeans(unit_vectors_a)
  mean_vector_b <- colMeans(unit_vectors_b)
  length_a <- sqrt(sum(mean_vector_a^2))
  length_b <- sqrt(sum(mean_vector_b^2))
  if (length_a == 0 || length_b == 0) {
    return(NA_real_)
  }
  sum(mean_vector_a * mean_vector_b) / (length_a * length_b)
}


#' Summarise the similarity of the wording for every pair of scales
#'
#' Fork: the mean vector of a scale is taken over those of its items that are
#' in a pair with an item of the other scale. Without `same_language_only`
#' these are all its items with an embedding. With it, an item that has no
#' partner in its own language in the other scale is left out, so that
#' `cosine_of_means` rests on the same items as the two other summaries of
#' the row. The alternative is one mean vector per scale from all its items,
#' whatever the other scale is.
#'
#' @param item_pairs The tibble returned by `build_item_pairs()`.
#' @param embeddings The checked matrix of embeddings the pairs were built
#'   from.
#' @return A tibble with one row per pair of scales that has pairs of items:
#'   `scale_a`, `scale_b`, `n_item_pairs`, `mean_cosine`, `mean_best_match`
#'   and `cosine_of_means`.
#' @noRd
summarise_scale_pair_similarity <- function(item_pairs, embeddings) {
  scale_pair <- build_scale_pair_key(item_pairs$scale_a, item_pairs$scale_b)
  unit_vectors <- scale_rows_to_unit_length(embeddings)

  summarise_one_pair <- function(one_scale_pair) {
    of_pair <- item_pairs[scale_pair == one_scale_pair, ]
    # Every item appears on one side of its pairs; both sides are collected,
    # so that every item of either scale gets its best match.
    best_match_of_item <- tapply(
      c(of_pair$cosine, of_pair$cosine),
      c(of_pair$item_a, of_pair$item_b),
      max
    )
    dplyr::tibble(
      scale_a = of_pair$scale_a[1],
      scale_b = of_pair$scale_b[1],
      n_item_pairs = nrow(of_pair),
      mean_cosine = mean(of_pair$cosine),
      mean_best_match = mean(best_match_of_item),
      # item_a is always an item of scale_a (see build_item_pairs()).
      cosine_of_means = compute_cosine_of_means(
        unit_vectors[unique(of_pair$item_a), , drop = FALSE],
        unit_vectors[unique(of_pair$item_b), , drop = FALSE]
      )
    )
  }
  do.call(rbind, lapply(unique(scale_pair), summarise_one_pair))
}


#' Look up the Jaccard index of pairs of scales
#'
#' @param scale_pairs A tibble with `scale_a` and `scale_b`.
#' @param jaccard_table The tibble returned by [jaccard_pairs()].
#' @return A numeric vector with one Jaccard index per row of `scale_pairs`.
#' @noRd
look_up_jaccard <- function(scale_pairs, jaccard_table) {
  wanted_key <- build_scale_pair_key(scale_pairs$scale_a, scale_pairs$scale_b)
  jaccard_key <- build_scale_pair_key(jaccard_table$scale_a, jaccard_table$scale_b)
  jaccard_table$jaccard[match(wanted_key, jaccard_key)]
}


#' Correlate the Jaccard index with the similarity of the wording
#'
#' Spearman's rank correlation, because neither the Jaccard index nor a mean
#' cosine has a scale on which equal steps mean the same.
#'
#' @param jaccard The Jaccard index of every pair of scales.
#' @param scale_pairs The tibble returned by
#'   `summarise_scale_pair_similarity()`, in the same order.
#' @param coding The level of the coding the Jaccard index belongs to.
#' @return A one-row tibble: `coding`, `n_scale_pairs`, `cor_best_match`,
#'   `cor_mean_cosine` and `cor_cosine_of_means`.
#' @noRd
summarise_scale_level <- function(jaccard, scale_pairs, coding) {
  correlate_ranks <- function(x, y) {
    is_complete <- !is.na(x) & !is.na(y)
    x <- x[is_complete]
    y <- y[is_complete]
    # A correlation needs at least three pairs and values that differ.
    if (length(x) < 3 || length(unique(x)) < 2 || length(unique(y)) < 2) {
      return(NA_real_)
    }
    stats::cor(x, y, method = "spearman")
  }
  dplyr::tibble(
    coding = coding,
    n_scale_pairs = sum(!is.na(jaccard)),
    cor_best_match = correlate_ranks(jaccard, scale_pairs$mean_best_match),
    cor_mean_cosine = correlate_ranks(jaccard, scale_pairs$mean_cosine),
    cor_cosine_of_means = correlate_ranks(jaccard, scale_pairs$cosine_of_means)
  )
}


#' Summarise how similar the items within each domain are
#'
#' @param item_pairs The tibble returned by `build_item_pairs()`.
#' @param bank The item bank the pairs were built from.
#' @param min_pairs Domains with fewer pairs of items are left out.
#' @return A tibble with one row per domain, least similar first: `domain`,
#'   `n_items`, `n_pairs`, `mean_cosine`.
#' @noRd
summarise_domain_coherence <- function(item_pairs, bank, min_pairs = 3) {
  domains <- unique(as.character(bank$domain))

  summarise_one_domain <- function(domain) {
    items_of_domain <- unique(as.character(bank$item_id[bank$domain == domain]))
    within_domain <- item_pairs[
      item_pairs$item_a %in% items_of_domain & item_pairs$item_b %in% items_of_domain,
    ]
    dplyr::tibble(
      domain = domain,
      n_items = length(unique(c(within_domain$item_a, within_domain$item_b))),
      n_pairs = nrow(within_domain),
      mean_cosine = if (nrow(within_domain) > 0) mean(within_domain$cosine) else NA_real_
    )
  }
  coherence <- do.call(rbind, lapply(domains, summarise_one_domain))
  coherence <- coherence[coherence$n_pairs >= min_pairs, ]
  coherence[order(coherence$mean_cosine), ]
}
