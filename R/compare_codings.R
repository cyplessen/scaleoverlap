# Agreement between codings of the same items.
#
# Coders are not a choice of the multiverse (see multiverse.R): the
# consensus of two raters is the coding to analyse. The codings it was made
# from, and any other coding of the same items such as a language model's,
# are compared here instead, as a check of reliability.

#' Agreement between codings of the same items
#'
#' Compares codings of the same items, pair by pair: two raters with each
#' other, each rater with the consensus, or a language model with the
#' consensus. This is where coders belong, rather than in
#' [multiverse_overlap()]: one rater alone is a less reliable version of the
#' consensus, not an equally good alternative to it, so the question is how
#' well the codings agree, not how the overlap changes with each.
#'
#' How much the overlap itself moves from one coding to another is
#' [summarise_overlap()] on each of them; see the article "Check how much the
#' overlap depends on your choices".
#'
#' @section Two kinds of agreement:
#' * `link_kappa`: Cohen's kappa over every pair of an item and a domain,
#'   each one decision, link or no link. This is the agreement of two raters
#'   who code into the same list of domains. Most decisions are "no link"
#'   for both raters, so the share of equal decisions is close to 1 for any
#'   two codings, and kappa is reported instead. It needs one list of
#'   domains in both codings (`same_domains = TRUE`); when the codings share
#'   no domain name, it is `NA`.
#' * `pair_kappa`: Cohen's kappa over every pair of items, each one
#'   decision: do the two items share content (at least one domain) or not.
#'   It needs no common list of domains, so it also compares a coding into
#'   groups of its own, such as a language model's blind sorting of the
#'   items, with the consensus.
#'
#' Both count every link, direct or indirect. Fork: the alternative is to
#' count only the direct links, which drops the decisions on compound items
#' where raters disagree most.
#'
#' @param codings A named list of item banks: the codings to compare. Items
#'   are matched by scale and `item_id`; only items in both codings of a
#'   pair are compared.
#' @param reference Optional: the name of one coding, such as
#'   `"consensus"`. Every other coding is then compared with it only. `NULL`
#'   (the default) compares every pair of codings.
#' @param same_domains Do the codings code into one list of domains, as
#'   raters with a codebook do? `TRUE` (the default) gives both kinds of
#'   agreement. `FALSE`, for codings into groups of their own such as a
#'   language model's blind sorting, gives `pair_kappa` only:
#'   `link_kappa` and `share_identical` are then `NA`, because group names
#'   that happen to match say nothing about agreement.
#'
#' @return A tibble with one row per pair of codings: `coding_a`,
#'   `coding_b`, `n_items` (items in both), `n_domains_a`, `n_domains_b`,
#'   `n_shared_domains` (domain names used by both), `share_identical`
#'   (share of items with exactly the same domains; `NA` when no domain name
#'   is shared), `link_kappa` and `pair_kappa`.
#'
#' @examples
#' consensus <- example_item_bank("depression")
#'
#' # Two made-up raters: rater A codes fatigue as energy loss, rater B codes
#' # every kind of insomnia as early insomnia.
#' rater_a <- consensus
#' rater_a$domain[rater_a$domain == "Fatigue"] <- "Energy loss"
#' rater_b <- consensus
#' insomnia <- c("Middle insomnia", "Late insomnia")
#' rater_b$domain[rater_b$domain %in% insomnia] <- "Early insomnia"
#'
#' compare_codings(list(consensus = consensus, rater_a = rater_a, rater_b = rater_b))
#' compare_codings(
#'   list(consensus = consensus, rater_a = rater_a, rater_b = rater_b),
#'   reference = "consensus"
#' )
#' @export
compare_codings <- function(codings, reference = NULL, same_domains = TRUE) {
  if (!is.list(codings) || is.data.frame(codings) || length(codings) < 2 ||
      !has_unique_names(codings)) {
    stop(
      "`codings` must be a named list of at least two item banks, for example ",
      "list(rater_a = bank_a, rater_b = bank_b).",
      call. = FALSE
    )
  }
  if (!is.logical(same_domains) || length(same_domains) != 1 || is.na(same_domains)) {
    stop("`same_domains` must be TRUE or FALSE.", call. = FALSE)
  }
  for (name in names(codings)) {
    codings[[name]] <- prepare_bank(codings[[name]])
  }

  coding_names <- names(codings)
  if (is.null(reference)) {
    pairs_of_codings <- utils::combn(coding_names, 2, simplify = FALSE)
  } else {
    if (length(reference) != 1 || !reference %in% coding_names) {
      stop(
        "`reference` must be the name of one coding: ",
        paste(coding_names, collapse = ", "), ".",
        call. = FALSE
      )
    }
    others <- setdiff(coding_names, reference)
    pairs_of_codings <- lapply(others, function(other) c(reference, other))
  }

  rows <- vector("list", length(pairs_of_codings))
  for (index in seq_along(pairs_of_codings)) {
    name_a <- pairs_of_codings[[index]][1]
    name_b <- pairs_of_codings[[index]][2]
    rows[[index]] <- compare_two_codings(
      codings[[name_a]],
      codings[[name_b]],
      same_domains = same_domains
    )
    rows[[index]] <- dplyr::bind_cols(
      dplyr::tibble(coding_a = name_a, coding_b = name_b),
      rows[[index]]
    )
  }
  dplyr::bind_rows(rows)
}


# ---- internal helpers --------------------------------------------------------

#' Agreement of two codings
#'
#' @param bank_a,bank_b Prepared item banks.
#' @param same_domains Do the two codings code into one list of domains?
#' @return A one-row tibble with the columns of compare_codings() after the
#'   two names.
#' @noRd
compare_two_codings <- function(bank_a, bank_b, same_domains) {
  # An item is its scale and its id: ids need only be unique within a scale.
  key_a <- paste(bank_a$scale, bank_a$item_id, sep = "\r")
  key_b <- paste(bank_b$scale, bank_b$item_id, sep = "\r")
  items <- intersect(unique(key_a), unique(key_b))
  if (length(items) < 2) {
    stop("Two codings share fewer than two items; nothing to compare.", call. = FALSE)
  }
  links_a <- unique(data.frame(item = key_a, domain = as.character(bank_a$domain)))
  links_b <- unique(data.frame(item = key_b, domain = as.character(bank_b$domain)))
  links_a <- links_a[links_a$item %in% items, ]
  links_b <- links_b[links_b$item %in% items, ]

  domains_a <- unique(links_a$domain)
  domains_b <- unique(links_b$domain)
  shared_domains <- intersect(domains_a, domains_b)

  linked_a <- build_item_domain_matrix(links_a, items, domains_a)
  linked_b <- build_item_domain_matrix(links_b, items, domains_b)

  # Link kappa: only meaningful when the two codings use the same names for
  # their domains, as two raters with one list of domains do.
  if (!same_domains || length(shared_domains) == 0) {
    link_kappa <- NA_real_
    share_identical <- NA_real_
  } else {
    all_domains <- union(domains_a, domains_b)
    full_a <- build_item_domain_matrix(links_a, items, all_domains)
    full_b <- build_item_domain_matrix(links_b, items, all_domains)
    link_kappa <- compute_binary_kappa(as.vector(full_a), as.vector(full_b))
    share_identical <- mean(rowSums(full_a != full_b) == 0)
  }

  # Pair kappa: do two items share at least one domain? This needs no common
  # names, only the same items.
  # Fork: "share at least one domain" makes every pair a yes/no decision.
  # The alternative, the Jaccard index of the two items' domains, would
  # weigh pairs that share some of several domains; the adjusted Rand index
  # would need one domain per item.
  share_a <- find_items_sharing_content(linked_a)
  share_b <- find_items_sharing_content(linked_b)
  pair_kappa <- compute_binary_kappa(share_a, share_b)

  dplyr::tibble(
    n_items = length(items),
    n_domains_a = length(domains_a),
    n_domains_b = length(domains_b),
    n_shared_domains = length(shared_domains),
    share_identical = share_identical,
    link_kappa = link_kappa,
    pair_kappa = pair_kappa
  )
}


#' Links as a logical matrix: items in rows, domains in columns
#'
#' @param links A data frame with `item` and `domain`.
#' @param items The items, in the order of the rows.
#' @param domains The domains, in the order of the columns.
#' @return A logical matrix.
#' @noRd
build_item_domain_matrix <- function(links, items, domains) {
  linked <- matrix(
    FALSE,
    nrow = length(items),
    ncol = length(domains),
    dimnames = list(items, domains)
  )
  linked[cbind(match(links$item, items), match(links$domain, domains))] <- TRUE
  linked
}


#' For every pair of items: do they share at least one domain?
#'
#' @param linked A logical matrix, items in rows, domains in columns.
#' @return A logical vector, one value per pair of items (the upper triangle
#'   of the item by item matrix, in the same order for every coding of the
#'   same items).
#' @noRd
find_items_sharing_content <- function(linked) {
  shared_counts <- tcrossprod(linked * 1)
  shared_counts[upper.tri(shared_counts)] > 0
}


#' Cohen's kappa of two yes/no ratings of the same decisions
#'
#' @param linked_a,linked_b Logical vectors of the same length.
#' @return Kappa, or `NA` when it is not defined: both codings give the same
#'   answer to every decision, so chance agreement is already 1.
#' @noRd
compute_binary_kappa <- function(linked_a, linked_b) {
  observed <- mean(linked_a == linked_b)
  share_a <- mean(linked_a)
  share_b <- mean(linked_b)
  expected <- share_a * share_b + (1 - share_a) * (1 - share_b)
  if (expected == 1) {
    return(NA_real_)
  }
  (observed - expected) / (1 - expected)
}
