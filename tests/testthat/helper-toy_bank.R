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
