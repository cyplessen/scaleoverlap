# The figure of label similarity against content similarity for every pair
# of scales, after Figure 4 of Wulff and Mata (2025).
#
# It does not look like the other figures of the package on purpose: it
# follows the original, with two axes in the middle and a list of names on
# each side, and it is the same figure as in the papers it was written for.
# One thing differs from the rules of plot_helpers.R: the colours are the two
# of the original (from the cividis palette). The heading of each list is
# black and has a short line in the colour of its pairs beside it, in place
# of a legend.

#' Name every pair of scales for the lists of the figure
#'
#' @param pairs Data frame from `build_label_content_pairs()`.
#' @param with_labels `TRUE` writes the label in front of each scale, on two
#'   lines: "Male role norms (MRNS) -" and "Masculine role (MRI)". `FALSE`
#'   writes the two scales on one line: "MRNS - MRI".
#' @return A character vector with one name per pair. A name of two lines has
#'   a line break in it.
#' @noRd
name_scale_pairs <- function(pairs, with_labels = TRUE) {
  if (with_labels) {
    paste0(pairs$label_a, " (", pairs$scale_a, ") \u2013\n", pairs$label_b, " (", pairs$scale_b, ")")
  } else {
    paste0(pairs$scale_a, " \u2013 ", pairs$scale_b)
  }
}

#' Lay out one list of candidate pairs, line by line
#'
#' The figure has a list of names on each side. This function decides what
#' stands on which line of one list. It knows nothing of the plot, so that
#' the content of a list can be tested without drawing.
#'
#' @param pair_names Names of the candidates of one kind, in the order in
#'   which they are to be listed. A name can have several lines.
#' @param n_pairs Number of all pairs of the figure, for the line "7 of 55
#'   pairs".
#' @param header,subtitle The two lines above the list.
#' @param n_names How many names are written out. If there are more
#'   candidates, the last line says how many are left out.
#' @return A data frame with one row per line of text: `text`, `role`
#'   ("header", "subtitle", "count", "name" or "more") and `line`, the place
#'   of the line counted from the top of the list (0 is the header; a new
#'   name starts a little lower than a line that continues a name).
#' @noRd
layout_candidate_list <- function(pair_names, n_pairs, header, subtitle, n_names = 15) {
  # How far apart the lines stand, in lines: a little air under the header
  # block and between two names, so that a name of two lines reads as one.
  gap_after_header_block <- 0.6
  gap_between_names <- 0.35

  n_candidates <- length(pair_names)
  listed_names <- utils::head(pair_names, n_names)
  n_left_out <- n_candidates - length(listed_names)

  text <- c(header, subtitle, paste(n_candidates, "of", n_pairs, "pairs"))
  role <- c("header", "subtitle", "count")
  line <- c(0, 1, 2)
  next_line <- 3 + gap_after_header_block

  for (pair_name in listed_names) {
    lines_of_name <- strsplit(pair_name, "\n", fixed = TRUE)[[1]]
    text <- c(text, lines_of_name)
    role <- c(role, rep("name", length(lines_of_name)))
    line <- c(line, next_line + seq_along(lines_of_name) - 1)
    next_line <- next_line + length(lines_of_name) + gap_between_names
  }
  if (n_left_out > 0) {
    text <- c(text, paste("and", n_left_out, "more"))
    role <- c(role, "more")
    line <- c(line, next_line)
  }

  data.frame(text = text, role = role, line = line, stringsAsFactors = FALSE)
}

#' Draw label similarity against content similarity for every pair of scales
#'
#' The figure follows Figure 4 of Wulff and Mata (2025). Every pair of scales
#' is one line: it starts on the left axis at the similarity of the two labels
#' and ends on the right axis at the similarity of the content of the two
#' scales. A line that falls from high to low is a jingle candidate (similar
#' labels, dissimilar content), a line that rises from low to high a jangle
#' candidate (dissimilar labels, similar content). Both kinds are coloured
#' and named in a list, the jingle candidates on the left and the jangle
#' candidates on the right. All other pairs are thin grey lines. The heading
#' of a list is black, like all text of the figure, and has a short line in
#' the colour of its pairs beside it, which is the key to the colours.
#'
#' What differs from the original. Wulff and Mata have 105,111 pairs and name
#' a selection of them; an item bank has a few dozen pairs. (1) The coloured
#' bars on the two axes show where the pairs lie that count as similar and as
#' dissimilar (their figure has brackets for this). A pair is coloured when
#' its line starts and ends in bars of the same colour. (2) Each list says how
#' many candidates there are. (3) Their second colour, a light beige, is
#' darkened, because a line needs a contrast of 3:1 against white to be seen
#' in print.
#'
#' The pairs are marked by [flag_jingle_jangle()] with the cut points given
#' here, so that the bars and the colours of the lines cannot disagree.
#'
#' @param pairs A data frame with one row per pair of scales, see
#'   [label_content_pairs()].
#' @param label_cuts,content_cuts Named vectors with `lower` and `upper`, see
#'   [flag_jingle_jangle()]. `NULL` uses thirds of the pairs.
#' @param label_column,content_column Names of the two similarity columns.
#' @param pair_names Character vector with the name of every pair, in the
#'   order of the rows of `pairs`. A name can have two lines. `NULL` writes
#'   the label in front of each scale, on two lines: "Mood (Scale A) -" and
#'   "Sleep (Scale B)". Where most scales carry the same label, pass shorter
#'   names, for example `paste(pairs$scale_a, "-", pairs$scale_b)`.
#' @param label_axis_title,content_axis_title Titles of the two axes.
#' @param jingle_subtitle,jangle_subtitle The line under the header of each
#'   list, which says in plain words what the candidates are.
#' @param n_names How many names each list writes out. The jingle candidates
#'   are listed from the least similar content, the jangle candidates from
#'   the most similar content. If there are more, the list ends with "and 12
#'   more".
#' @param similarity_limits The range of both axes. Both axes have the same
#'   range, so that the slope of a line can be read.
#' @param line_height Height of one line of a list, in units of similarity.
#'   The default fits a figure about 4.6 inches high. Raise it when the lines
#'   of a list run into each other in a flatter figure.
#'
#' @return A ggplot object. Text is 9, 8 and 7 points high, meant for a figure
#'   as wide as a page (about 7.2 inches).
#'
#' @references
#' Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
#' taxonomic incommensurability in psychological measurement. *Nature Human
#' Behaviour, 9*(5), 944-954. \doi{10.1038/s41562-024-02089-y}
#'
#' @examples
#' # Six pairs of four scales with made-up similarities.
#' pairs <- data.frame(
#'   scale_a = c("A", "A", "A", "B", "B", "C"),
#'   scale_b = c("B", "C", "D", "C", "D", "D"),
#'   label_a = c("Mood", "Mood", "Mood", "Affect", "Affect", "Sleep"),
#'   label_b = c("Affect", "Sleep", "Rest", "Sleep", "Rest", "Rest"),
#'   label_similarity = c(0.9, 0.1, 0.2, 0.5, 0.3, 0.8),
#'   content_similarity = c(0.1, 0.9, 0.8, 0.5, 0.4, 0.9)
#' )
#' plot_label_against_content(
#'   pairs,
#'   label_cuts = c(lower = 0.3, upper = 0.7),
#'   content_cuts = c(lower = 0.3, upper = 0.7)
#' )
#' @export
plot_label_against_content <- function(pairs,
                                       label_cuts = NULL,
                                       content_cuts = NULL,
                                       label_column = "label_similarity",
                                       content_column = "content_similarity",
                                       pair_names = NULL,
                                       label_axis_title = "Label\nsimilarity",
                                       content_axis_title = "Content\nsimilarity",
                                       jingle_subtitle = "Similar labels, dissimilar content",
                                       jangle_subtitle = "Dissimilar labels, similar content",
                                       n_names = 15,
                                       similarity_limits = c(0, 1),
                                       line_height = 0.045) {
  if (!is.data.frame(pairs)) {
    stop("`pairs` must be a data frame with one row per pair of scales.", call. = FALSE)
  }
  if (is.null(pair_names)) {
    pair_names <- name_scale_pairs(pairs)
  }
  # The cut points are found here and not left to flag_jingle_jangle(),
  # because the bars on the axes are drawn from the same values.
  if (is.null(label_cuts)) {
    label_cuts <- find_tertile_cuts(pairs[[label_column]])
  }
  if (is.null(content_cuts)) {
    content_cuts <- find_tertile_cuts(pairs[[content_column]])
  }
  if (length(pair_names) != nrow(pairs)) {
    stop("`pair_names` needs one name for every row of `pairs`.", call. = FALSE)
  }
  flagged <- flag_jingle_jangle(pairs, label_cuts, content_cuts, label_column, content_column)
  label_similarity <- flagged[[label_column]]
  content_similarity <- flagged[[content_column]]
  bottom <- similarity_limits[1]
  top <- similarity_limits[2]
  if (any(c(label_similarity, content_similarity) < bottom) || any(c(label_similarity, content_similarity) > top)) {
    stop(
      "Some similarities lie outside `similarity_limits`. ",
      "Widen the limits, so that no line is cut off.",
      call. = FALSE
    )
  }
  no_pair_beyond_a_cut <- c(
    !any(label_similarity >= label_cuts[["upper"]]), !any(label_similarity <= label_cuts[["lower"]]),
    !any(content_similarity >= content_cuts[["upper"]]), !any(content_similarity <= content_cuts[["lower"]])
  )
  if (any(no_pair_beyond_a_cut)) {
    stop(
      "No pair lies beyond one of the cut points, so nothing can count as ",
      "similar or as dissimilar there.",
      call. = FALSE
    )
  }

  # ---- colours and sizes ----
  # The two colours come from the cividis palette, as in the original, which
  # stays readable with red-green colour blindness and in grey print. The
  # second one is a darker step than the original's beige (see above).
  # Fork: no text is drawn in either colour, because text is never drawn in a
  # series colour in our figures (it reads worse than black and ties the
  # meaning to the colour alone). The heading of a list is black and has a
  # short line in the colour of its pairs beside it. The alternative is a
  # heading in the colour of its pairs, which needs no key.
  jingle_colour <- "#00204D"
  jangle_colour <- "#8C7F3F"
  other_line_colour <- "#D2D2D2"
  axis_colour <- "#9A9A9A"
  quiet_text_colour <- "#5F5F5F"
  # ggplot2 measures text in millimetres; the sizes are given in points.
  to_text_size <- function(points) points / ggplot2::.pt

  # ---- where things stand from left to right (0 is the left edge, 1 the right) ----
  # The two axes stand close together in the middle, as in the original, and
  # leave the sides to the two lists.
  x_label_axis <- 0.42
  x_content_axis <- 0.58
  tick_length <- 0.006
  x_label_ticks <- x_label_axis - 0.012
  x_content_ticks <- x_content_axis + 0.012
  x_jingle_list <- 0.36
  x_jangle_list <- 0.64
  # The key of a list is a short line beside its heading, on the side of the
  # axes. The heading moves away from the axes by the key and a small gap.
  key_length <- 0.03
  key_gap <- 0.008

  # ---- the lists ----
  is_jingle <- flagged$candidate == "Jingle candidate"
  is_jangle <- flagged$candidate == "Jangle candidate"
  is_other <- flagged$candidate == "Neither"
  # Fork: a list starts with the pair whose content is most at odds with its
  # labels: the least similar content for the jingle candidates, the most
  # similar content for the jangle candidates. The alternative is the order
  # of the label similarity.
  jingle_order <- which(is_jingle)[order(content_similarity[is_jingle], -label_similarity[is_jingle])]
  jangle_order <- which(is_jangle)[order(-content_similarity[is_jangle], label_similarity[is_jangle])]
  jingle_list <- layout_candidate_list(
    pair_names[jingle_order], n_pairs = nrow(flagged),
    header = "Jingle candidates", subtitle = jingle_subtitle, n_names = n_names
  )
  jangle_list <- layout_candidate_list(
    pair_names[jangle_order], n_pairs = nrow(flagged),
    header = "Jangle candidates", subtitle = jangle_subtitle, n_names = n_names
  )
  # The lists start above the axes, level with the titles of the axes.
  list_top <- top + 3.3 * line_height
  find_height_of_lines <- function(candidate_list) list_top - (candidate_list$line + 0.5) * line_height
  jingle_list$y <- find_height_of_lines(jingle_list)
  jangle_list$y <- find_height_of_lines(jangle_list)
  # Every line of a list ends (left list) or starts (right list) at the edge
  # of the list, except for the heading, which leaves room for the key.
  jingle_list$x <- x_jingle_list
  jingle_list$x[jingle_list$role == "header"] <- x_jingle_list - key_length - key_gap
  jangle_list$x <- x_jangle_list
  jangle_list$x[jangle_list$role == "header"] <- x_jangle_list + key_length + key_gap
  jingle_header_y <- jingle_list$y[jingle_list$role == "header"]
  jangle_header_y <- jangle_list$y[jangle_list$role == "header"]
  lowest_line <- min(jingle_list$y, jangle_list$y)
  plot_bottom <- bottom - 0.7 * line_height
  if (lowest_line < plot_bottom) {
    warning(
      "A list of names runs past the bottom of the figure. ",
      "Write out fewer names (`n_names`) or lower `line_height` and make the figure higher.",
      call. = FALSE
    )
  }
  colour_of_role <- function(candidate_list) {
    colour <- rep("black", nrow(candidate_list))
    colour[candidate_list$role %in% c("subtitle", "count", "more")] <- quiet_text_colour
    colour
  }
  size_of_role <- function(candidate_list) {
    to_text_size(ifelse(candidate_list$role == "header", 9, 8))
  }

  tick_values <- pretty(similarity_limits, n = 5)
  tick_values <- tick_values[tick_values >= bottom & tick_values <= top]
  tick_labels <- formatC(tick_values, format = "f", digits = 1)

  # ---- the plot, built from the back to the front ----
  plot <- ggplot2::ggplot() +
    ggplot2::coord_cartesian(xlim = c(0, 1), ylim = c(plot_bottom, list_top), expand = FALSE, clip = "off") +
    ggplot2::theme_void() +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      plot.margin = ggplot2::margin(6, 6, 6, 6)
    )

  # All other pairs: thin grey lines at the back.
  if (any(is_other)) {
    plot <- plot + ggplot2::annotate(
      "segment",
      x = x_label_axis, xend = x_content_axis,
      y = label_similarity[is_other], yend = content_similarity[is_other],
      colour = other_line_colour, linewidth = 0.3
    )
  }

  # The two axes with their ticks.
  plot <- plot +
    ggplot2::annotate(
      "segment",
      x = c(x_label_axis, x_content_axis), xend = c(x_label_axis, x_content_axis),
      y = bottom, yend = top, colour = axis_colour, linewidth = 0.3
    ) +
    ggplot2::annotate(
      "segment",
      x = x_label_axis, xend = x_label_axis - tick_length,
      y = tick_values, yend = tick_values, colour = axis_colour, linewidth = 0.3
    ) +
    ggplot2::annotate(
      "segment",
      x = x_content_axis, xend = x_content_axis + tick_length,
      y = tick_values, yend = tick_values, colour = axis_colour, linewidth = 0.3
    ) +
    ggplot2::annotate(
      "text", x = x_label_ticks, y = tick_values, label = tick_labels,
      hjust = 1, size = to_text_size(7), colour = quiet_text_colour
    ) +
    ggplot2::annotate(
      "text", x = x_content_ticks, y = tick_values, label = tick_labels,
      hjust = 0, size = to_text_size(7), colour = quiet_text_colour
    ) +
    ggplot2::annotate(
      "text", x = x_label_axis, y = top + 0.9 * line_height, label = label_axis_title,
      vjust = 0, lineheight = 0.95, size = to_text_size(9)
    ) +
    ggplot2::annotate(
      "text", x = x_content_axis, y = top + 0.9 * line_height, label = content_axis_title,
      vjust = 0, lineheight = 0.95, size = to_text_size(9)
    )

  # The bars on the axes: where the pairs lie that count as similar and as
  # dissimilar. A jingle candidate starts in the upper bar on the left and
  # ends in the lower bar on the right, a jangle candidate the other way
  # round. A bar covers the values that are there, not the whole axis beyond
  # the cut point, so that it also shows how narrow a third of the pairs is.
  # The round ends keep a bar visible when it has no length (in a paper with
  # two labels, "similar labels" is one value: the same label).
  similar_labels <- range(label_similarity[label_similarity >= label_cuts[["upper"]]])
  dissimilar_labels <- range(label_similarity[label_similarity <= label_cuts[["lower"]]])
  similar_content <- range(content_similarity[content_similarity >= content_cuts[["upper"]]])
  dissimilar_content <- range(content_similarity[content_similarity <= content_cuts[["lower"]]])
  plot <- plot +
    ggplot2::annotate(
      "segment",
      x = c(x_label_axis, x_content_axis), xend = c(x_label_axis, x_content_axis),
      y = c(similar_labels[1], dissimilar_content[1]), yend = c(similar_labels[2], dissimilar_content[2]),
      colour = jingle_colour, linewidth = 0.9, lineend = "round"
    ) +
    ggplot2::annotate(
      "segment",
      x = c(x_label_axis, x_content_axis), xend = c(x_label_axis, x_content_axis),
      y = c(dissimilar_labels[1], similar_content[1]), yend = c(dissimilar_labels[2], similar_content[2]),
      colour = jangle_colour, linewidth = 0.9, lineend = "round"
    )

  # The candidates. The jingle candidates are drawn last, as in the original.
  if (any(is_jangle)) {
    plot <- plot + ggplot2::annotate(
      "segment",
      x = x_label_axis, xend = x_content_axis,
      y = label_similarity[is_jangle], yend = content_similarity[is_jangle],
      colour = jangle_colour, linewidth = 0.55
    )
  }
  if (any(is_jingle)) {
    plot <- plot + ggplot2::annotate(
      "segment",
      x = x_label_axis, xend = x_content_axis,
      y = label_similarity[is_jingle], yend = content_similarity[is_jingle],
      colour = jingle_colour, linewidth = 0.55
    )
  }

  # The two lists: the jingle candidates end at the left of the axes, the
  # jangle candidates start at the right of them.
  plot <- plot +
    ggplot2::annotate(
      "text", x = jingle_list$x, y = jingle_list$y, label = jingle_list$text,
      hjust = 1, size = size_of_role(jingle_list), colour = colour_of_role(jingle_list)
    ) +
    ggplot2::annotate(
      "text", x = jangle_list$x, y = jangle_list$y, label = jangle_list$text,
      hjust = 0, size = size_of_role(jangle_list), colour = colour_of_role(jangle_list)
    )

  # The two keys, beside the headings. They are as heavy as the bars on the
  # axes, so that the colour can be told on so short a line. A key is drawn
  # also for a list without candidates, so that the two lists look alike.
  plot +
    ggplot2::annotate(
      "segment",
      x = x_jingle_list - key_length, xend = x_jingle_list,
      y = jingle_header_y, yend = jingle_header_y,
      colour = jingle_colour, linewidth = 0.9, lineend = "round"
    ) +
    ggplot2::annotate(
      "segment",
      x = x_jangle_list, xend = x_jangle_list + key_length,
      y = jangle_header_y, yend = jangle_header_y,
      colour = jangle_colour, linewidth = 0.9, lineend = "round"
    )
}
