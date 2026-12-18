# A toy item bank small enough to compute every expected value by hand.
#
# Coverage (D = direct, i = indirect, . = not covered):
#
#             A   B   C
#   sad       D   D   .
#   sleep     D   i   .
#   fatigue   D   .   .
#   appetite  .   i   .
#   guilt     .   .   D
#
# Domain sets: A = {sad, sleep, fatigue}, B = {sad, sleep, appetite}, C = {guilt}
#
# Jaccard, direct and indirect coverage counted alike:
#   A-B: shared {sad, sleep} = 2, union 4  -> 0.50
#   A-C: shared 0, union 4                 -> 0.00
#   B-C: shared 0, union 4                 -> 0.00
#
# Jaccard, direct coverage only (B keeps only sad):
#   A-B: shared {sad} = 1, union {sad, sleep, fatigue} = 3 -> 1/3
make_toy_bank <- function() {
  raw <- data.frame(
    item_id = c("a1", "a2", "a3", "b1", "b2", "c1"),
    scale = c("A", "A", "A", "B", "B", "C"),
    domain = c("sad", "sleep", "fatigue", "sad", "sleep; appetite", "guilt"),
    stringsAsFactors = FALSE
  )
  as_item_bank(raw)
}


# A bank with `n_scales` scales, for the tests of what happens past the last
# colour of the palette. Every scale has one item on a shared domain and one
# on a domain of its own.
make_wide_bank <- function(n_scales) {
  scales <- sprintf("Scale %02d", seq_len(n_scales))
  raw <- data.frame(
    item_id = c(paste0(scales, " item 1"), paste0(scales, " item 2")),
    scale = c(scales, scales),
    domain = c(rep("shared", n_scales), paste("own domain of", scales)),
    stringsAsFactors = FALSE
  )
  as_item_bank(raw)
}


# A toy bank with embeddings, for the embedding check. Three scales, six
# items, four domains, two themes. Item b1 is a compound item (two domains).
# Item c2 has no embedding, as an item without stored wording would.
#
#   item  scale  domains            theme  embedding  language
#   a1    A      Sad mood           Mood   (1, 0)     en
#   a2    A      Fatigue            Body   (0, 1)     en
#   b1    B      Sad mood, Crying   Mood   (1, 0)     de
#   b2    B      Sleep              Body   (0, 2)     de
#   c1    C      Crying             Mood   (1, 1)     en
#   c2    C      Sleep              Body   none       none
#
# Two dimensions, so every cosine can be read off: a1 and b1 point the same
# way, a2 and b2 too (b2 is twice as long, which must not matter), and c1
# lies halfway between the two directions (cosine 1 / sqrt(2) with all
# others).
#
# The eight pairs of items from different scales:
#   a1-b1  1.00  same domain          a2-b1  0.00  different theme
#   a1-b2  0.00  different theme      a2-b2  1.00  same theme
#   a1-c1  0.71  same theme           a2-c1  0.71  different theme
#   b1-c1  0.71  same domain          b2-c1  0.71  different theme
#
# Jaccard of the domains (c2 counts, the index uses the whole bank):
#   A = {Sad mood, Fatigue}, B = {Sad mood, Crying, Sleep}, C = {Crying, Sleep}
#   A-B 1/4, A-C 0, B-C 2/3
make_toy_embedding_bank <- function() {
  raw <- data.frame(
    item_id = c("a1", "a2", "b1", "b2", "c1", "c2"),
    scale = c("A", "A", "B", "B", "C", "C"),
    domain = c("Sad mood", "Fatigue", "Sad mood; Crying", "Sleep", "Crying", "Sleep"),
    stringsAsFactors = FALSE
  )
  as_item_bank(raw)
}

make_toy_theme_bank <- function() {
  raw <- data.frame(
    item_id = c("a1", "a2", "b1", "b2", "c1", "c2"),
    scale = c("A", "A", "B", "B", "C", "C"),
    domain = c("Mood", "Body", "Mood", "Body", "Mood", "Body"),
    stringsAsFactors = FALSE
  )
  as_item_bank(raw)
}

make_toy_embeddings <- function() {
  rbind(a1 = c(1, 0), a2 = c(0, 1), b1 = c(1, 0), b2 = c(0, 2), c1 = c(1, 1))
}

make_toy_language <- function() {
  c(a1 = "en", a2 = "en", b1 = "de", b2 = "de", c1 = "en")
}


# Simulated embeddings with a known truth: `n_scales` scales, each with two
# items on each of six domains. An item is the direction of its domain times
# `domain_signal`, plus noise. With a large signal the items of one domain
# are close; with a signal of 0 the embeddings are noise only and the coding
# says nothing about similarity.
simulate_embedding_check <- function(domain_signal, seed, n_scales = 4) {
  set.seed(seed)
  n_dimensions <- 20
  raw <- expand.grid(
    replicate = 1:2,
    domain = paste("Domain", 1:6),
    scale = paste("Scale", seq_len(n_scales)),
    stringsAsFactors = FALSE
  )
  raw$item_id <- paste0("item_", seq_len(nrow(raw)))

  domain_directions <- matrix(stats::rnorm(6 * n_dimensions), nrow = 6)
  rownames(domain_directions) <- paste("Domain", 1:6)
  noise <- matrix(stats::rnorm(nrow(raw) * n_dimensions), nrow = nrow(raw))
  embeddings <- domain_signal * domain_directions[raw$domain, ] + noise
  rownames(embeddings) <- raw$item_id

  list(bank = as_item_bank(raw), embeddings = embeddings)
}
