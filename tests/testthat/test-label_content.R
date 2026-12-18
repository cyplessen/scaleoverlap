# The comparison of labels and content is tested on made-up vectors in two
# dimensions, where every cosine can be worked out by hand, and on simulated
# scales with a planted jingle and a planted jangle. The figure is tested by
# reading what it draws from its layers.

# Three scales in two dimensions. Scale A has two items that point in
# different directions, B one item, C two items of which one (c2) has no
# vector, as an item without wording would. Item a2 is three times as long as
# the others, which must not matter. Scales A and B carry the same label, C
# another one at a right angle.
make_toy_label_bank <- function() {
  raw <- data.frame(
    item_id = c("a1", "a2", "b1", "c1", "c2"),
    scale = c("A", "A", "B", "C", "C"),
    construct = c("Mood", "Mood", "Mood", "Sleep", "Sleep"),
    domain = c("sad", "tired", "sad", "tired", "tired"),
    stringsAsFactors = FALSE
  )
  as_item_bank(raw)
}
make_toy_item_vectors <- function() {
  rbind(a1 = c(1, 0), a2 = c(0, 3), b1 = c(1, 0), c1 = c(0, 1))
}
make_toy_label_vectors <- function() {
  rbind(Mood = c(2, 0), Sleep = c(0, 1))
}
halfway <- 1 / sqrt(2)

find_pair <- function(pairs, scale_a, scale_b) {
  pairs[pairs$scale_a == scale_a & pairs$scale_b == scale_b, ]
}

# ---- vectors of scales and their cosines ----

test_that("rows are scaled to length 1", {
  unit_rows <- scale_rows_to_unit_length(rbind(c(3, 4), c(0, 2)))
  expect_equal(unit_rows, rbind(c(0.6, 0.8), c(0, 1)))
})

test_that("a scale vector is the mean of its items, each counted the same", {
  scale_vectors <- compute_scale_vectors(make_toy_item_vectors(), make_toy_label_bank())

  expect_equal(rownames(scale_vectors), c("A", "B", "C"))
  # a2 is three times as long as a1 and still counts the same.
  expect_equal(unname(scale_vectors["A", ]), c(0.5, 0.5))
  expect_equal(unname(scale_vectors["B", ]), c(1, 0))
  # c2 has no vector, so C rests on c1 alone.
  expect_equal(unname(scale_vectors["C", ]), c(0, 1))
})

test_that("a scale without any item vector is left out", {
  bank <- make_toy_label_bank()
  vectors_without_b <- make_toy_item_vectors()[c("a1", "a2", "c1"), ]

  scale_vectors <- compute_scale_vectors(vectors_without_b, bank)
  expect_equal(rownames(scale_vectors), c("A", "C"))
})

test_that("an item coded to two domains counts once", {
  raw <- data.frame(
    item_id = c("a1", "a2", "b1"),
    scale = c("A", "A", "B"),
    domain = c("sad; tired", "tired", "sad"),
    stringsAsFactors = FALSE
  )
  bank <- as_item_bank(raw)
  # a1 has two rows in the bank. If it counted twice, A would lean towards a1.
  scale_vectors <- compute_scale_vectors(make_toy_item_vectors(), bank)
  expect_equal(unname(scale_vectors["A", ]), c(0.5, 0.5))
})

test_that("the cosine does not depend on the length of the vectors", {
  similarity <- compute_cosine_similarity(rbind(a = c(1, 0), b = c(5, 5), c = c(0, 2)))

  expect_equal(similarity["a", "b"], halfway)
  expect_equal(similarity["a", "c"], 0)
  expect_equal(unname(diag(similarity)), c(1, 1, 1))
})

# ---- label_content_pairs() ----

test_that("label_content_pairs() holds every pair once, with the cosines known by hand", {
  pairs <- label_content_pairs(
    make_toy_label_bank(), make_toy_item_vectors(), make_toy_label_vectors()
  )
  expect_s3_class(pairs, "tbl_df")
  expect_equal(nrow(pairs), 3)

  pair_ab <- find_pair(pairs, "A", "B")
  expect_true(pair_ab$same_label)
  expect_equal(pair_ab$label_similarity, 1)
  expect_equal(pair_ab$content_similarity, halfway)

  pair_bc <- find_pair(pairs, "B", "C")
  expect_false(pair_bc$same_label)
  expect_equal(pair_bc$label_similarity, 0)
  expect_equal(pair_bc$content_similarity, 0)

  pair_ac <- find_pair(pairs, "A", "C")
  expect_equal(c(pair_ac$label_a, pair_ac$label_b), c("Mood", "Sleep"))
  expect_equal(pair_ac$content_similarity, halfway)
})

test_that("label_content_pairs() leaves out a scale without embeddings", {
  vectors_without_b <- make_toy_item_vectors()[c("a1", "a2", "c1"), ]
  pairs <- label_content_pairs(make_toy_label_bank(), vectors_without_b, make_toy_label_vectors())

  expect_equal(nrow(pairs), 1)
  expect_equal(c(pairs$scale_a, pairs$scale_b), c("A", "C"))
})

test_that("label_content_pairs() says what is missing", {
  bank <- make_toy_label_bank()

  # No embedding matches an item of the bank.
  wrong_ids <- make_toy_item_vectors()
  rownames(wrong_ids) <- c("x1", "x2", "x3", "x4")
  expect_error(
    label_content_pairs(bank, wrong_ids, make_toy_label_vectors()),
    "Fewer than two scales"
  )
  # A label without a vector is named.
  expect_error(
    label_content_pairs(bank, make_toy_item_vectors(), make_toy_label_vectors()["Mood", , drop = FALSE]),
    "No label vector for: Sleep"
  )
  # A bank without constructs has no labels.
  bank_without_constructs <- bank
  bank_without_constructs$construct <- NA_character_
  expect_error(
    label_content_pairs(bank_without_constructs, make_toy_item_vectors(), make_toy_label_vectors()),
    "needs a `construct`"
  )
})

test_that("only the scales asked for are compared, in the order given", {
  scale_vectors <- compute_scale_vectors(make_toy_item_vectors(), make_toy_label_bank())
  pairs <- build_label_content_pairs(scale_vectors, make_toy_label_vectors(), c(C = "Sleep", A = "Mood"))

  expect_equal(nrow(pairs), 1)
  expect_equal(c(pairs$scale_a, pairs$scale_b), c("C", "A"))
  expect_error(
    build_label_content_pairs(scale_vectors, make_toy_label_vectors(), c(A = "Mood", D = "Mood")),
    "No item vectors for: D"
  )
})

# ---- flag_jingle_jangle() ----

test_that("the tertile cuts leave a third of the values on either side", {
  cuts <- find_tertile_cuts(1:9)

  expect_equal(names(cuts), c("lower", "upper"))
  expect_equal(sum(1:9 <= cuts[["lower"]]), 3)
  expect_equal(sum(1:9 >= cuts[["upper"]]), 3)
})

test_that("jingle and jangle candidates are the pairs where labels and content disagree", {
  pairs <- data.frame(
    label_similarity = c(0.9, 0.1, 0.5, 0.9, 0.1, 0.7, 0.3),
    content_similarity = c(0.2, 0.8, 0.5, 0.8, 0.2, 0.3, 0.7)
  )
  cuts <- c(lower = 0.3, upper = 0.7)
  flagged <- flag_jingle_jangle(pairs, label_cuts = cuts, content_cuts = cuts)

  expect_equal(
    as.character(flagged$candidate),
    c(
      "Jingle candidate",  # similar labels, dissimilar content
      "Jangle candidate",  # dissimilar labels, similar content
      "Neither",           # in the middle on both
      "Neither",           # similar on both
      "Neither",           # dissimilar on both
      "Jingle candidate",  # exactly on both cuts counts
      "Jangle candidate"
    )
  )
  expect_equal(levels(flagged$candidate), c("Jingle candidate", "Jangle candidate", "Neither"))
})

test_that("without cut points, thirds of the pairs are used", {
  # Nine pairs. The labels rise from 0.1 to 0.9 and the content falls, so the
  # top third of the labels is the bottom third of the content and the other
  # way round: three jingle and three jangle candidates.
  pairs <- data.frame(
    label_similarity = seq(0.1, 0.9, by = 0.1),
    content_similarity = seq(0.9, 0.1, by = -0.1)
  )
  flagged <- flag_jingle_jangle(pairs)

  expect_equal(
    as.character(flagged$candidate),
    c(rep("Jangle candidate", 3), rep("Neither", 3), rep("Jingle candidate", 3))
  )
})

test_that("cuts that would let a pair be both are refused", {
  pairs <- data.frame(label_similarity = 0.5, content_similarity = 0.5)

  expect_error(
    flag_jingle_jangle(pairs, c(lower = 0.5, upper = 0.5), c(lower = 0.3, upper = 0.7)),
    "lower cut has to be smaller"
  )
  expect_error(
    flag_jingle_jangle(pairs, c(0.3, 0.7), c(lower = 0.3, upper = 0.7)),
    "named `lower` and `upper`"
  )
  # When all pairs have the same label similarity, thirds give no cuts.
  same_labels <- data.frame(label_similarity = c(1, 1, 1), content_similarity = c(0.1, 0.5, 0.9))
  expect_error(flag_jingle_jangle(same_labels), "set the cuts by hand")
})

test_that("other column names can be used, and a missing column is named", {
  pairs <- data.frame(label_cosine = c(0.9, 0.1), scale_cosine = c(0.1, 0.9))
  flagged <- flag_jingle_jangle(
    pairs, c(lower = 0.3, upper = 0.7), c(lower = 0.3, upper = 0.7),
    label_column = "label_cosine", content_column = "scale_cosine"
  )

  expect_equal(as.character(flagged$candidate), c("Jingle candidate", "Jangle candidate"))
  expect_error(flag_jingle_jangle(pairs), "`label_similarity`")
})

# ---- simulation with a known truth ----

# Four constructs, each a direction in a space of 50 dimensions. Eight scales,
# two per construct, ten items per scale: an item is the direction of its
# construct plus noise. Six scales carry the label of their construct. Scale 7
# measures construct 4 and carries the label of construct 1 (a jingle with
# scales 1 and 2). Scale 8 measures construct 4 under a label of its own (a
# jangle with scale 7: same content, different label).
simulate_labelled_scales <- function(noise_sd, seed = 2026) {
  set.seed(seed)
  n_dimensions <- 50
  construct_directions <- matrix(stats::rnorm(4 * n_dimensions), nrow = 4)
  construct_of_scale <- c(1, 1, 2, 2, 3, 3, 4, 4)
  label_of_scale <- c(
    "Label 1", "Label 1", "Label 2", "Label 2", "Label 3", "Label 3", "Label 1", "Label 5"
  )

  item_rows <- list()
  bank_rows <- list()
  for (scale_number in seq_along(construct_of_scale)) {
    for (item_number in 1:10) {
      item_id <- paste0("s", scale_number, "_", item_number)
      direction <- construct_directions[construct_of_scale[scale_number], ]
      item_rows[[item_id]] <- direction + stats::rnorm(n_dimensions, sd = noise_sd)
      bank_rows[[item_id]] <- data.frame(
        item_id = item_id,
        scale = paste0("S", scale_number),
        construct = label_of_scale[scale_number],
        domain = paste0("domain ", construct_of_scale[scale_number]),
        stringsAsFactors = FALSE
      )
    }
  }
  # The label vectors: one per construct, plus the label of scale 8, which
  # points away from all four constructs. "Label 4" is carried by no scale.
  label_vectors <- rbind(construct_directions, stats::rnorm(n_dimensions))
  rownames(label_vectors) <- c("Label 1", "Label 2", "Label 3", "Label 4", "Label 5")

  list(
    bank = as_item_bank(do.call(rbind, bank_rows)),
    embeddings = do.call(rbind, item_rows),
    label_embeddings = label_vectors
  )
}

test_that("the planted jingle and jangle pairs are found in simulated scales", {
  simulated <- simulate_labelled_scales(noise_sd = 1)
  pairs <- label_content_pairs(simulated$bank, simulated$embeddings, simulated$label_embeddings)
  expect_equal(nrow(pairs), choose(8, 2))

  # The cut points lie between the two levels that the simulation knows:
  # unrelated labels or scales have a similarity near 0, the same label or
  # construct a similarity near 1. Thirds are not used here on purpose: they
  # are relative, and among the many unrelated pairs of this simulation chance
  # alone decides which third is the lowest.
  flagged <- flag_jingle_jangle(
    pairs,
    label_cuts = c(lower = 0.4, upper = 0.8),
    content_cuts = c(lower = 0.4, upper = 0.8)
  )
  # Planted jingles: scale 7 carries the label of scales 1 and 2 and measures
  # something else.
  expect_equal(as.character(find_pair(flagged, "S1", "S7")$candidate), "Jingle candidate")
  expect_equal(as.character(find_pair(flagged, "S2", "S7")$candidate), "Jingle candidate")
  # Planted jangle: scales 7 and 8 measure the same thing under different labels.
  expect_equal(as.character(find_pair(flagged, "S7", "S8")$candidate), "Jangle candidate")
  # Pairs that are what their labels say: same label, same content.
  expect_equal(as.character(find_pair(flagged, "S1", "S2")$candidate), "Neither")
  expect_equal(as.character(find_pair(flagged, "S3", "S4")$candidate), "Neither")
  # Exactly three candidates were planted, and no other pair is flagged.
  expect_equal(sum(flagged$candidate != "Neither"), 3)
})

test_that("content similarity is high within a construct and near zero between constructs", {
  simulated <- simulate_labelled_scales(noise_sd = 1)
  pairs <- label_content_pairs(simulated$bank, simulated$embeddings, simulated$label_embeddings)

  expect_gt(find_pair(pairs, "S1", "S2")$content_similarity, 0.8)
  expect_lt(abs(find_pair(pairs, "S1", "S3")$content_similarity), 0.4)
})

# ---- embed_labels() ----

test_that("embed_labels() embeds every construct once, in the order of the bank", {
  # A made-up model in place of Python, as in the tests of embed_items().
  local_mocked_bindings(embed_text = function(text, model) cbind(nchar(text), 1))

  label_embeddings <- embed_labels(make_toy_label_bank(), model = "made-up")

  expect_equal(rownames(label_embeddings), c("Mood", "Sleep"))
  expect_equal(unname(label_embeddings[, 1]), c(4, 5))
  expect_equal(attr(label_embeddings, "model"), "made-up")
})

test_that("embed_labels() needs constructs and the name of one model", {
  local_mocked_bindings(embed_text = function(text, model) cbind(nchar(text), 1))
  bank_without_constructs <- make_toy_label_bank()
  bank_without_constructs$construct <- NA_character_

  expect_error(embed_labels(bank_without_constructs), "No scale of `bank` has a `construct`")
  expect_error(embed_labels(make_toy_label_bank(), model = c("a", "b")), "name of one model")
})

# ---- names of the pairs and the lists of the figure ----

test_that("a pair is named with its labels on two lines, or by its scales on one", {
  pairs <- data.frame(
    scale_a = c("A", "A"), scale_b = c("B", "C"),
    label_a = c("Mood", "Mood"), label_b = c("Sleep", "Mood"),
    stringsAsFactors = FALSE
  )

  expect_equal(
    name_scale_pairs(pairs),
    c("Mood (A) \u2013\nSleep (B)", "Mood (A) \u2013\nMood (C)")
  )
  expect_equal(name_scale_pairs(pairs, with_labels = FALSE), c("A \u2013 B", "A \u2013 C"))
})

test_that("a list has a header block, one line per line of a name, and says what it leaves out", {
  candidate_list <- layout_candidate_list(
    c("A \u2013 B", "A \u2013\nC", "B \u2013 C"),
    n_pairs = 10, header = "Jingle candidates",
    subtitle = "Similar labels, dissimilar content", n_names = 2
  )

  expect_equal(
    candidate_list$text,
    c(
      "Jingle candidates", "Similar labels, dissimilar content", "3 of 10 pairs",
      "A \u2013 B", "A \u2013", "C", "and 1 more"
    )
  )
  expect_equal(candidate_list$role, c("header", "subtitle", "count", "name", "name", "name", "more"))
  # The lines go down the page, and the second line of a name follows the
  # first at a distance of exactly one line.
  expect_true(all(diff(candidate_list$line) > 0))
  expect_equal(candidate_list$line[6] - candidate_list$line[5], 1)
  # A new name starts lower than a line that continues a name.
  expect_gt(candidate_list$line[5] - candidate_list$line[4], 1)
})

test_that("a list without candidates keeps its header block and says 0", {
  candidate_list <- layout_candidate_list(
    character(0), n_pairs = 10, header = "Jangle candidates",
    subtitle = "Dissimilar labels, similar content"
  )

  expect_equal(candidate_list$role, c("header", "subtitle", "count"))
  expect_equal(candidate_list$text[3], "0 of 10 pairs")
})

# ---- the figure ----

# Six pairs with known places: one jingle candidate (labels 0.9, content 0.1),
# two jangle candidates, three others.
make_figure_pairs <- function() {
  data.frame(
    scale_a = c("A", "A", "A", "B", "B", "C"),
    scale_b = c("B", "C", "D", "C", "D", "D"),
    label_a = "Mood", label_b = "Sleep",
    label_similarity = c(0.9, 0.1, 0.2, 0.5, 0.8, 0.5),
    content_similarity = c(0.1, 0.9, 0.8, 0.5, 0.9, 0.2),
    stringsAsFactors = FALSE
  )
}
figure_cuts <- c(lower = 0.3, upper = 0.7)

# The lines of the pairs run from the left axis to the right axis. Count the
# lines of one colour over all layers of a plot.
count_pair_lines <- function(plot, colour) {
  n_lines <- 0
  for (layer in seq_along(plot$layers)) {
    layer_table <- ggplot2::layer_data(plot, layer)
    if ("xend" %in% names(layer_table)) {
      is_pair_line <- layer_table$x == 0.42 & layer_table$xend == 0.58 & layer_table$colour == colour
      n_lines <- n_lines + sum(is_pair_line)
    }
  }
  n_lines
}

# All text of a plot, over all layers, with the place and the colour of every
# line.
find_text_of_plot <- function(plot) {
  text_table <- data.frame(label = character(0), x = numeric(0), y = numeric(0), colour = character(0))
  for (layer in seq_along(plot$layers)) {
    layer_table <- ggplot2::layer_data(plot, layer)
    if ("label" %in% names(layer_table)) {
      text_table <- rbind(text_table, layer_table[c("label", "x", "y", "colour")])
    }
  }
  text_table
}
list_text_of_plot <- function(plot) {
  as.character(find_text_of_plot(plot)$label)
}

# The keys beside the two headings: short level lines outside the two axes,
# where the lists stand (left of 0.36 and right of 0.64). Returns one row per
# key with its colour and where it lies.
find_key_lines <- function(plot) {
  keys <- data.frame(colour = character(0), x = numeric(0), xend = numeric(0), y = numeric(0))
  for (layer in seq_along(plot$layers)) {
    layer_table <- ggplot2::layer_data(plot, layer)
    if ("xend" %in% names(layer_table)) {
      is_key <- layer_table$y == layer_table$yend & (layer_table$xend <= 0.36 | layer_table$x >= 0.64)
      keys <- rbind(keys, layer_table[is_key, c("colour", "x", "xend", "y")])
    }
  }
  keys
}

test_that("the figure draws one line per pair and colours the candidates", {
  plot <- plot_label_against_content(
    make_figure_pairs(), label_cuts = figure_cuts, content_cuts = figure_cuts
  )

  expect_s3_class(plot, "ggplot")
  expect_equal(count_pair_lines(plot, "#00204D"), 1)  # jingle candidate
  expect_equal(count_pair_lines(plot, "#8C7F3F"), 2)  # jangle candidates
  expect_equal(count_pair_lines(plot, "#D2D2D2"), 3)  # all other pairs
})

test_that("no text is drawn in a series colour and each heading has a key in the colour of its pairs", {
  plot <- plot_label_against_content(
    make_figure_pairs(), label_cuts = figure_cuts, content_cuts = figure_cuts
  )
  text_table <- find_text_of_plot(plot)
  # Text is black or the quiet grey, never the colour of a kind of pair.
  expect_setequal(unique(text_table$colour), c("black", "#5F5F5F"))

  keys <- find_key_lines(plot)
  expect_equal(nrow(keys), 2)
  # The key of the jingle candidates lies left of the axes, the other right.
  jingle_key <- keys[keys$colour == "#00204D", ]
  jangle_key <- keys[keys$colour == "#8C7F3F", ]
  expect_equal(nrow(jingle_key), 1)
  expect_equal(nrow(jangle_key), 1)
  expect_lt(jingle_key$xend, 0.42)
  expect_gt(jangle_key$x, 0.58)
  # Each key is level with its heading.
  jingle_heading <- text_table[text_table$label == "Jingle candidates", ]
  jangle_heading <- text_table[text_table$label == "Jangle candidates", ]
  expect_equal(jingle_key$y, jingle_heading$y)
  expect_equal(jangle_key$y, jangle_heading$y)
  # The heading does not run into its key: it ends left of the left key and
  # starts right of the right key.
  expect_lt(jingle_heading$x, jingle_key$x)
  expect_gt(jangle_heading$x, jangle_key$xend)
})

test_that("the figure names the candidates and nothing else, in the order of their content", {
  pairs <- make_figure_pairs()
  plot <- plot_label_against_content(
    pairs, label_cuts = figure_cuts, content_cuts = figure_cuts,
    pair_names = name_scale_pairs(pairs, with_labels = FALSE)
  )
  text <- list_text_of_plot(plot)

  expect_true("A \u2013 B" %in% text)           # the jingle candidate
  expect_true("1 of 6 pairs" %in% text)
  expect_true("2 of 6 pairs" %in% text)
  expect_false("B \u2013 C" %in% text)          # not a candidate
  expect_false("B \u2013 D" %in% text)          # similar labels and similar content
  # Jangle candidates are listed from the most similar content: A-C (0.9)
  # before A-D (0.8).
  expect_lt(which(text == "A \u2013 C"), which(text == "A \u2013 D"))
})

test_that("the figure lists at most n_names names and says how many it leaves out", {
  pairs <- make_figure_pairs()
  plot <- plot_label_against_content(
    pairs, label_cuts = figure_cuts, content_cuts = figure_cuts,
    pair_names = name_scale_pairs(pairs, with_labels = FALSE), n_names = 1
  )
  text <- list_text_of_plot(plot)

  expect_true("A \u2013 C" %in% text)
  expect_false("A \u2013 D" %in% text)
  expect_true("and 1 more" %in% text)
})

test_that("the figure uses thirds of the pairs when no cut points are given", {
  # A third of six pairs is two pairs. Most similar labels: A-B (0.9) and B-D
  # (0.8). Least similar content: A-B (0.1) and C-D (0.2). Only A-B is both,
  # so there is one jingle candidate. Least similar labels: A-C (0.1) and A-D
  # (0.2). Most similar content: A-C and B-D (both 0.9). Only A-C is both, so
  # there is one jangle candidate.
  plot <- plot_label_against_content(make_figure_pairs())

  expect_equal(count_pair_lines(plot, "#00204D"), 1)
  expect_equal(count_pair_lines(plot, "#8C7F3F"), 1)
  expect_equal(count_pair_lines(plot, "#D2D2D2"), 4)
  expect_silent(ggplot2::ggplot_build(plot))
})

test_that("the figure can be drawn when there is no candidate of one kind", {
  no_jangle <- make_figure_pairs()
  no_jangle$content_similarity[2:3] <- 0.5
  plot <- plot_label_against_content(no_jangle, label_cuts = figure_cuts, content_cuts = figure_cuts)

  expect_equal(count_pair_lines(plot, "#8C7F3F"), 0)
  expect_true("0 of 6 pairs" %in% list_text_of_plot(plot))
  # The empty list keeps its key, so that the two lists look alike.
  expect_equal(sum(find_key_lines(plot)$colour == "#8C7F3F"), 1)
  # Building the plot is what a device does before it draws: it must not fail.
  expect_silent(ggplot2::ggplot_build(plot))
})

test_that("the figure reads other column names", {
  renamed <- make_figure_pairs()
  names(renamed)[names(renamed) == "label_similarity"] <- "label_cosine"
  names(renamed)[names(renamed) == "content_similarity"] <- "scale_cosine"
  plot <- plot_label_against_content(
    renamed, label_cuts = figure_cuts, content_cuts = figure_cuts,
    label_column = "label_cosine", content_column = "scale_cosine"
  )

  expect_equal(count_pair_lines(plot, "#00204D"), 1)
})

test_that("the figure refuses what it cannot draw truthfully", {
  pairs <- make_figure_pairs()

  # A similarity outside the axes would be cut off.
  negative <- pairs
  negative$content_similarity[1] <- -0.1
  expect_error(
    plot_label_against_content(negative, label_cuts = figure_cuts, content_cuts = figure_cuts),
    "outside"
  )
  # A name for every pair.
  expect_error(
    plot_label_against_content(pairs, figure_cuts, figure_cuts, pair_names = c("A", "B")),
    "one name for every row"
  )
  # Cut points beyond all pairs leave nothing to call similar.
  expect_error(
    plot_label_against_content(
      pairs, label_cuts = c(lower = 0.3, upper = 0.95), content_cuts = figure_cuts
    ),
    "beyond one of the cut points"
  )
  expect_error(plot_label_against_content("not a table"), "must be a data frame")
})

test_that("the figure warns when a list is longer than the figure", {
  many_pairs <- data.frame(
    scale_a = paste0("A", 1:40), scale_b = paste0("B", 1:40),
    label_a = "Mood", label_b = "Sleep",
    label_similarity = c(rep(0.9, 30), rep(0.1, 10)),
    content_similarity = c(rep(0.1, 30), rep(0.9, 10)),
    stringsAsFactors = FALSE
  )

  expect_warning(
    plot_label_against_content(
      many_pairs, label_cuts = figure_cuts, content_cuts = figure_cuts, n_names = 30
    ),
    "runs past the bottom"
  )
})

test_that("the whole way from a bank to the figure works on the simulated scales", {
  simulated <- simulate_labelled_scales(noise_sd = 1)
  pairs <- label_content_pairs(simulated$bank, simulated$embeddings, simulated$label_embeddings)
  # Some cosines of unrelated directions are below zero, so the axes start
  # lower than the default.
  plot <- plot_label_against_content(
    pairs,
    label_cuts = c(lower = 0.4, upper = 0.8),
    content_cuts = c(lower = 0.4, upper = 0.8),
    similarity_limits = c(-0.5, 1)
  )

  expect_equal(count_pair_lines(plot, "#00204D"), 2)  # S1-S7 and S2-S7
  expect_equal(count_pair_lines(plot, "#8C7F3F"), 1)  # S7-S8
  expect_true(any(grepl("Label 1 \\(S1\\)", list_text_of_plot(plot))))
})
