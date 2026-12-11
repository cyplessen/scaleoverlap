# Two figures of the pairwise overlap between scales.
#
# plot_jaccard_heatmap() shows every pair, plot_scale_overlap() shows how each
# scale relates to all the others. Neither uses bars: a mean of a handful of
# pairwise values hides the spread, so the single values are always drawn.

#' Heat map of the pairwise Jaccard index
#'
#' The lower triangle of the Jaccard matrix. Every cell is one pair of scales,
#' its value is printed in the cell and its colour runs from light (little
#' shared content) to dark (much shared content).
#'
#' @inheritParams jaccard_pairs
#' @param title,subtitle,caption Text of the figure. `NULL` writes a default
#'   from the data, `""` leaves the element out.
#' @param text_size Size of the numbers in the cells, in millimetres as in
#'   [ggplot2::geom_text()].
#'
#' @return A ggplot object.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' plot_jaccard_heatmap(bank)
#' @export
plot_jaccard_heatmap <- function(bank,
                                 direct_only = FALSE,
                                 title = NULL,
                                 subtitle = NULL,
                                 caption = NULL,
                                 text_size = 3.4) {
  bank <- prepare_bank(bank, min_scales = 2)
  scales <- levels(bank$scale)
  pairs <- jaccard_pairs(bank, direct_only = direct_only)

  # jaccard_pairs() lists each pair with the earlier scale first. Putting the
  # earlier scale on the x axis and the later one on the y axis fills exactly
  # the lower triangle. The first scale then never appears as a row and the
  # last never as a column, so both are left off the axes.
  column_levels <- scales[-length(scales)]
  row_levels <- rev(scales[-1])

  # The colour scale ends at the largest observed value, rounded up, so the
  # full range from light to dark is used. Fork: a fixed 0 to 1 scale would
  # make figures of different item banks comparable, at the price of little
  # contrast when all values are small.
  largest_value <- max(pairs$jaccard, na.rm = TRUE)
  upper_limit <- max(ceiling(largest_value * 10) / 10, 0.1)

  pairs$label <- format_jaccard(pairs$jaccard)
  # White text on dark cells, dark text on light cells.
  pairs$label_colour <- ifelse(
    !is.na(pairs$jaccard) & pairs$jaccard > 0.6 * upper_limit,
    "white",
    ink_primary
  )

  if (is.null(title)) {
    title <- "How much content two scales share"
  }
  if (is.null(subtitle)) {
    overview <- summarise_overlap(bank, direct_only = direct_only)
    subtitle <- wrap_text(paste0(
      "Jaccard index for every pair of scales: 0 = no shared content domain, ",
      "1 = identical content. Mean ", format_jaccard(overview$mean_jaccard),
      ", range ", format_jaccard(overview$min_jaccard),
      " to ", format_jaccard(overview$max_jaccard), "."
    ))
  }
  if (is.null(caption)) {
    caption <- "Jaccard index = domains covered by both scales / domains covered by at least one."
  }

  ggplot2::ggplot(
    data = pairs,
    mapping = ggplot2::aes(x = .data$scale_a, y = .data$scale_b)
  ) +
    # The white border separates the cells without drawing a line around them.
    ggplot2::geom_tile(
      mapping = ggplot2::aes(fill = .data$jaccard),
      colour = "white", linewidth = 1.2
    ) +
    ggplot2::geom_text(
      mapping = ggplot2::aes(label = .data$label, colour = .data$label_colour),
      size = text_size
    ) +
    ggplot2::scale_colour_identity() +
    ggplot2::scale_fill_gradient(
      low = sequential_low, high = sequential_high,
      limits = c(0, upper_limit), na.value = gridline_colour,
      guide = "none"
    ) +
    ggplot2::scale_x_discrete(limits = column_levels) +
    ggplot2::scale_y_discrete(limits = row_levels) +
    ggplot2::coord_fixed() +
    ggplot2::labs(
      title = title, subtitle = subtitle, caption = caption,
      x = NULL, y = NULL
    ) +
    theme_overlap() +
    ggplot2::theme(
      panel.grid.major = ggplot2::element_blank(),
      axis.text = ggplot2::element_text(face = "bold")
    )
}


#' Dot plot of how much each scale overlaps with the others
#'
#' One row per scale. The small points are the Jaccard indices with each of
#' the other scales, the large point is their mean. Scales are sorted by the
#' mean, so the scale that shares most content with the rest is at the top.
#'
#' If the bank has a `construct` column with more than one construct, pairs of
#' scales that target the same construct are drawn in a second colour. Scales
#' of the same construct should overlap more than scales of different
#' constructs; this figure shows whether they do.
#'
#' @inheritParams jaccard_pairs
#' @inheritParams plot_jaccard_heatmap
#'
#' @return A ggplot object.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' plot_scale_overlap(bank)
#'
#' wellbeing <- example_item_bank("wellbeing")
#' plot_scale_overlap(wellbeing)
#' @export
plot_scale_overlap <- function(bank,
                               direct_only = FALSE,
                               title = NULL,
                               subtitle = NULL,
                               caption = NULL,
                               text_size = 3.2) {
  bank <- prepare_bank(bank, min_scales = 2)
  pairs <- jaccard_pairs(bank, direct_only = direct_only)

  # Every pair tells something about both of its scales, so it is listed
  # twice: once in the row of scale A and once in the row of scale B.
  pairs_by_scale <- rbind(
    data.frame(
      scale = pairs$scale_a, other_scale = pairs$scale_b,
      jaccard = pairs$jaccard, same_construct = pairs$same_construct
    ),
    data.frame(
      scale = pairs$scale_b, other_scale = pairs$scale_a,
      jaccard = pairs$jaccard, same_construct = pairs$same_construct
    )
  )

  scale_means <- summarise_scales(bank, direct_only = direct_only)
  scale_means$scale <- as.character(scale_means$scale)
  scale_means$label <- format_jaccard(scale_means$mean_jaccard)

  # Ascending order, because ggplot draws the first level at the bottom.
  scale_levels <- scale_means$scale[order(scale_means$mean_jaccard)]
  overall_mean <- mean(pairs$jaccard, na.rm = TRUE)

  # Constructs only matter for this figure when they split the pairs into two
  # groups. With one construct, or none, all pairs are drawn alike.
  has_construct_contrast <- any(pairs$same_construct %in% TRUE) &&
    any(pairs$same_construct %in% FALSE)
  pairs_by_scale$pair_type <- "Pair of scales"
  if (has_construct_contrast) {
    pairs_by_scale$pair_type <- ifelse(
      pairs_by_scale$same_construct %in% TRUE,
      "Same construct",
      "Different construct"
    )
  }
  pair_colours <- c(
    "Pair of scales" = "#9c9c9c",
    "Different construct" = "#9c9c9c",
    "Same construct" = series_colours[2]
  )

  largest_value <- max(pairs$jaccard, na.rm = TRUE)
  upper_limit <- max(ceiling(largest_value * 10) / 10, 0.2)

  if (is.null(title)) {
    title <- "How much each scale overlaps with the others"
  }
  if (is.null(subtitle)) {
    subtitle <- wrap_text(paste0(
      "Small points: Jaccard index with each other scale. ",
      "Large point: their mean. ",
      "Vertical line: mean of all pairs (", format_jaccard(overall_mean), ")."
    ))
  }
  if (is.null(caption)) {
    caption <- "Jaccard index: 0 = no shared content domain, 1 = identical content."
  }

  plot <- ggplot2::ggplot() +
    ggplot2::geom_vline(
      xintercept = overall_mean, colour = baseline_colour, linewidth = 0.5
    ) +
    ggplot2::geom_point(
      data = pairs_by_scale,
      mapping = ggplot2::aes(x = .data$jaccard, y = .data$scale, colour = .data$pair_type),
      size = 1.9, alpha = 0.8, na.rm = TRUE
    ) +
    ggplot2::geom_point(
      data = scale_means,
      mapping = ggplot2::aes(x = .data$mean_jaccard, y = .data$scale),
      # The white ring keeps the mean readable where it sits on top of a pair.
      shape = 21, fill = series_colours[1], colour = "white", size = 4, stroke = 1.1
    ) +
    # The mean is written above its point: the row itself is taken by the
    # single pairs, the space above it is free.
    ggplot2::geom_text(
      data = scale_means,
      mapping = ggplot2::aes(x = .data$mean_jaccard, y = .data$scale, label = .data$label),
      vjust = -1.15, size = text_size, fontface = "bold", colour = ink_primary
    ) +
    ggplot2::scale_colour_manual(values = pair_colours) +
    ggplot2::scale_x_continuous(
      limits = c(0, upper_limit),
      breaks = seq(0, upper_limit, by = 0.1),
      expand = ggplot2::expansion(mult = c(0.02, 0.04))
    ) +
    ggplot2::scale_y_discrete(
      limits = scale_levels,
      expand = ggplot2::expansion(add = c(0.6, 0.9))
    ) +
    ggplot2::labs(
      title = title, subtitle = subtitle, caption = caption,
      x = "Jaccard index", y = NULL
    ) +
    theme_overlap() +
    ggplot2::theme(axis.text.y = ggplot2::element_text(face = "bold"))

  # A legend with a single entry says nothing the subtitle does not say.
  if (!has_construct_contrast) {
    plot <- plot + ggplot2::guides(colour = "none")
  }

  plot
}
