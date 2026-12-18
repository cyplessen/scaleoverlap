# The figure of coded overlap against the similarity of the wording for every
# pair of scales.
#
# It shares its look with plot_label_against_content() and not with the other
# figures of the package: the same two colours (from the cividis palette) and
# lists of names beside the panel, each with a small key in front of its
# heading in place of a legend. The two figures answer the same kind of
# question in the papers they were written for, so a reader of both should
# see that they belong together.

#' Widen the range of some values to round numbers
#'
#' The axes of the figure start and end at a multiple of `step`, so that the
#' ticks stand at round numbers and no point sits on the frame by accident.
#'
#' @param values Numeric vector.
#' @param step The limits are multiples of this number.
#' @return `c(lower, upper)`.
#' @noRd
round_limits_outward <- function(values, step = 0.1) {
  # A tiny tolerance keeps 0.8 from being pushed to 0.9 by the way computers
  # store decimal numbers.
  tolerance <- 1e-9
  lower <- floor(min(values) / step + tolerance) * step
  upper <- ceiling(max(values) / step - tolerance) * step
  c(lower, upper)
}

#' Draw coded overlap against wording similarity for every pair of scales
#'
#' One point per pair of scales: across, how much coded content the two
#' scales share; up, how similar their wording is. The two corners where the
#' measures disagree are shaded. Their pairs are drawn in colour, and with
#' their own shape, so that the figure also reads in grey print, and they are
#' named in two lists beside the panel. The upper list belongs to the upper
#' left corner, the lower list to the lower right corner. The heading of a
#' list is black, like all text of the figure, and starts with a point of the
#' shape and colour of its pairs, which is the key to the colours and shapes.
#'
#' The pairs are marked by [flag_coding_wording_disagreement()] with the cut
#' points given here, so that the shaded corners and the colours of the
#' points cannot disagree.
#'
#' Use this figure when the scales of a bank (nearly) all carry the same
#' label. Where the labels differ, [plot_label_against_content()] shows
#' whether scales with similar names ask about similar things.
#'
#' Fork: the names stand in lists and are not tied to their points by lines.
#' The points of a corner lie close together, so lines would cross and names
#' at the points would overlap. The alternative is a label at every point
#' with the package ggrepel, which would be a new dependency.
#'
#' @param pairs A data frame with one row per pair of scales that holds both
#'   measures: the table `scale_pairs` of [check_embedding()].
#' @param overlap_cuts,wording_cuts Named vectors with `lower` and `upper`,
#'   see [flag_coding_wording_disagreement()]. `NULL` uses thirds of the
#'   pairs.
#' @param overlap_column,wording_column Names of the two columns.
#' @param pair_names Character vector with the name of every pair, in the
#'   order of the rows of `pairs`. `NULL` writes the two scales: "Scale A -
#'   Scale B".
#' @param overlap_axis_title,wording_axis_title Titles of the two axes.
#' @param n_names How many pairs a list names at most. The upper list starts
#'   with the most similar wording, the lower list with the least similar.
#'   If there are more pairs, the list ends with "and 3 more".
#' @param line_height Height of one line of a list, as a share of the height
#'   of the panel. The default fits a figure about 4.6 inches high.
#' @param list_margin Width of the space for the lists to the right of the
#'   panel, in points (72 points are one inch).
#'
#' @return A ggplot object. Text is 9, 8 and 7 points high, meant for a figure
#'   as wide as a page (about 7.2 inches) and 4.6 inches high.
#'
#' @examples
#' # Six pairs of four scales with made-up values. With a coded bank and
#' # embeddings, the table comes from check_embedding(bank, embeddings)$scale_pairs.
#' pairs <- data.frame(
#'   scale_a = c("A", "A", "B", "A", "B", "C"),
#'   scale_b = c("B", "C", "C", "D", "D", "D"),
#'   jaccard = c(0.6, 0.1, 0.6, 0.1, 0.3, 0.4),
#'   cosine_of_means = c(0.3, 0.8, 0.8, 0.3, 0.5, 0.6)
#' )
#' plot_overlap_against_wording(
#'   pairs,
#'   overlap_cuts = c(lower = 0.2, upper = 0.5),
#'   wording_cuts = c(lower = 0.4, upper = 0.7)
#' )
#' @export
plot_overlap_against_wording <- function(pairs,
                                         overlap_cuts = NULL,
                                         wording_cuts = NULL,
                                         overlap_column = "jaccard",
                                         wording_column = "cosine_of_means",
                                         pair_names = NULL,
                                         overlap_axis_title = "Coded overlap (Jaccard index)",
                                         wording_axis_title = "Wording similarity",
                                         n_names = 12,
                                         line_height = 0.048,
                                         list_margin = 185) {
  # The cut points are settled here and not left to
  # flag_coding_wording_disagreement(), because the shaded corners are drawn
  # from the same values.
  cuts <- find_overlap_wording_cuts(pairs, overlap_cuts, wording_cuts, overlap_column, wording_column)
  overlap_cuts <- cuts$overlap
  wording_cuts <- cuts$wording
  if (is.null(pair_names)) {
    pair_names <- paste0(pairs$scale_a, " \u2013 ", pairs$scale_b)
  }
  if (length(pair_names) != nrow(pairs)) {
    stop("`pair_names` needs one name for every row of `pairs`.", call. = FALSE)
  }
  flagged <- flag_coding_wording_disagreement(pairs, overlap_cuts, wording_cuts, overlap_column, wording_column)
  overlap <- flagged[[overlap_column]]
  wording <- flagged[[wording_column]]
  is_alike_differently <- flagged$disagreement == "Coded alike, worded differently"
  is_apart_alike <- flagged$disagreement == "Coded apart, worded alike"
  is_neither <- flagged$disagreement == "Neither"

  # ---- colours and sizes: the same as in plot_label_against_content() ----
  # Two colours of the cividis palette, which stay apart with red-green colour
  # blindness and in grey print.
  # Fork: no text is drawn in either colour, because text is never drawn in a
  # series colour in our figures. The heading of a list is black and starts
  # with a point of the shape and colour of its pairs. The alternative is a
  # heading in the colour of its pairs, which needs no key.
  alike_differently_colour <- "#00204D"
  apart_alike_colour <- "#8C7F3F"
  # Triangles for the second kind of pair, so that the two kinds differ in
  # shape as well. 19 is the filled circle, 17 the filled triangle.
  alike_differently_shape <- 19
  apart_alike_shape <- 17
  size_of_flagged_points <- 2.2
  other_point_colour <- "#9A9A9A"
  axis_colour <- "#9A9A9A"
  quiet_text_colour <- "#5F5F5F"
  # ggplot2 measures text in millimetres; the sizes are given in points.
  to_text_size <- function(points) points / ggplot2::.pt

  # ---- the panel ----
  overlap_limits <- round_limits_outward(overlap)
  wording_limits <- round_limits_outward(wording)
  # Ticks at every multiple of 0.2 inside the limits.
  find_ticks <- function(limits) {
    tolerance <- 1e-9
    seq(ceiling(limits[1] * 5 - tolerance), floor(limits[2] * 5 + tolerance)) / 5
  }

  # ---- the two lists ----
  # A list starts with the pair whose wording is most at odds with its coded
  # overlap: the most similar wording in the upper list, the least similar in
  # the lower one.
  apart_alike_names <- pair_names[is_apart_alike][order(-wording[is_apart_alike])]
  alike_differently_names <- pair_names[is_alike_differently][order(wording[is_alike_differently])]
  layout_list <- function(names_of_pairs, header, subtitle) {
    listed_names <- utils::head(names_of_pairs, n_names)
    n_left_out <- length(names_of_pairs) - length(listed_names)
    text <- c(header, subtitle, paste(length(names_of_pairs), "of", nrow(flagged), "pairs"), listed_names)
    role <- c("header", "quiet", "quiet", rep("name", length(listed_names)))
    # A little air between the three lines on top and the names.
    line <- c(0, 1, 2, 3.3 + seq_along(listed_names) - 1)
    if (n_left_out > 0) {
      text <- c(text, paste("and", n_left_out, "more"))
      role <- c(role, "quiet")
      line <- c(line, max(line) + 1)
    }
    data.frame(text = text, role = role, line = line, stringsAsFactors = FALSE)
  }
  upper_list <- layout_list(apart_alike_names, "Coded apart, worded alike", "Low overlap, similar wording")
  lower_list <- layout_list(alike_differently_names, "Coded alike, worded differently", "High overlap, dissimilar wording")
  # The lists stand to the right of the panel, in the units of the two axes.
  # The upper list hangs from the top of the panel and the lower list stands
  # on its bottom, so that each is level with its corner.
  line_step <- line_height * diff(wording_limits)
  list_x <- overlap_limits[2] + 0.075 * diff(overlap_limits)
  upper_list$y <- wording_limits[2] - (upper_list$line + 0.4) * line_step
  lower_list$y <- wording_limits[1] + (max(lower_list$line) - lower_list$line + 0.4) * line_step
  # The key of a list stands where its lines start, and the heading starts a
  # little further right, after the key. All other lines start at `list_x`.
  key_x <- list_x + 0.012 * diff(overlap_limits)
  header_x <- list_x + 0.034 * diff(overlap_limits)
  upper_list$x <- ifelse(upper_list$role == "header", header_x, list_x)
  lower_list$x <- ifelse(lower_list$role == "header", header_x, list_x)
  upper_header_y <- upper_list$y[upper_list$role == "header"]
  lower_header_y <- lower_list$y[lower_list$role == "header"]
  if (max(lower_list$y) > min(upper_list$y) - line_step) {
    warning(
      "The two lists of names run into each other. ",
      "Write out fewer names (`n_names`) or lower `line_height` and make the figure higher.",
      call. = FALSE
    )
  }
  colour_of_role <- function(list_of_lines) {
    colour <- rep("black", nrow(list_of_lines))
    colour[list_of_lines$role == "quiet"] <- quiet_text_colour
    colour
  }
  size_of_role <- function(list_of_lines) {
    to_text_size(ifelse(list_of_lines$role == "header", 9, 8))
  }

  # ---- the plot, built from the back to the front ----
  plot <- ggplot2::ggplot() +
    # The two corners where coding and wording disagree.
    ggplot2::annotate(
      "rect",
      xmin = overlap_limits[1], xmax = overlap_cuts[["lower"]],
      ymin = wording_cuts[["upper"]], ymax = wording_limits[2],
      fill = apart_alike_colour, alpha = 0.10
    ) +
    ggplot2::annotate(
      "rect",
      xmin = overlap_cuts[["upper"]], xmax = overlap_limits[2],
      ymin = wording_limits[1], ymax = wording_cuts[["lower"]],
      fill = alike_differently_colour, alpha = 0.07
    )
  if (any(is_neither)) {
    plot <- plot + ggplot2::annotate(
      "point", x = overlap[is_neither], y = wording[is_neither],
      colour = other_point_colour, size = 1.5
    )
  }
  if (any(is_alike_differently)) {
    plot <- plot + ggplot2::annotate(
      "point", x = overlap[is_alike_differently], y = wording[is_alike_differently],
      colour = alike_differently_colour, size = size_of_flagged_points, shape = alike_differently_shape
    )
  }
  if (any(is_apart_alike)) {
    plot <- plot + ggplot2::annotate(
      "point", x = overlap[is_apart_alike], y = wording[is_apart_alike],
      colour = apart_alike_colour, size = size_of_flagged_points, shape = apart_alike_shape
    )
  }
  plot <- plot +
    ggplot2::annotate(
      "text", x = upper_list$x, y = upper_list$y, label = upper_list$text, hjust = 0,
      size = size_of_role(upper_list), colour = colour_of_role(upper_list)
    ) +
    ggplot2::annotate(
      "text", x = lower_list$x, y = lower_list$y, label = lower_list$text, hjust = 0,
      size = size_of_role(lower_list), colour = colour_of_role(lower_list)
    ) +
    # The two keys: a point like the points of the pairs, in front of each
    # heading. A key is drawn also for a list without pairs, so that the two
    # lists look alike.
    ggplot2::annotate(
      "point", x = key_x, y = upper_header_y,
      colour = apart_alike_colour, size = size_of_flagged_points, shape = apart_alike_shape
    ) +
    ggplot2::annotate(
      "point", x = key_x, y = lower_header_y,
      colour = alike_differently_colour, size = size_of_flagged_points, shape = alike_differently_shape
    ) +
    ggplot2::scale_x_continuous(overlap_axis_title, breaks = find_ticks(overlap_limits)) +
    ggplot2::scale_y_continuous(wording_axis_title, breaks = find_ticks(wording_limits)) +
    # clip = "off" lets the lists stand outside the panel, in the right margin.
    ggplot2::coord_cartesian(xlim = overlap_limits, ylim = wording_limits, clip = "off") +
    ggplot2::theme_minimal(base_size = 9) +
    ggplot2::theme(
      panel.grid = ggplot2::element_blank(),
      axis.line = ggplot2::element_line(colour = axis_colour, linewidth = 0.3),
      axis.ticks = ggplot2::element_line(colour = axis_colour, linewidth = 0.3),
      axis.text = ggplot2::element_text(size = 7, colour = quiet_text_colour),
      axis.title = ggplot2::element_text(size = 9),
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      plot.margin = ggplot2::margin(t = 10, r = list_margin, b = 6, l = 6, unit = "pt")
    )
  plot
}
