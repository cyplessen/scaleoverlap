# The coverage matrix: the same information as the radial plot, as a grid.
#
# The radial plot is the figure people recognise from Fried (2017). The matrix
# is easier to read exactly: domain names are horizontal, and the number of
# scales that cover a domain is printed at the end of each row.

#' Dot matrix of which scale covers which content domain
#'
#' One row per content domain, one column per scale. A filled point means the
#' scale has an item of its own for the domain, a hollow point means the
#' domain is only part of a broader item. The last column counts the scales
#' that cover the domain.
#'
#' @inheritParams plot_coverage_radial
#'
#' @return A ggplot object. The figure needs about 0.2 inches of height per
#'   domain plus 2 inches for titles; [suggest_matrix_height()] does the sum.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' plot_coverage_matrix(bank)
#' @export
plot_coverage_matrix <- function(bank,
                                 colour_by = c("scale", "construct"),
                                 domain_order = c("frequency", "data", "alphabetical"),
                                 colours = NULL,
                                 title = NULL,
                                 subtitle = NULL,
                                 caption = NULL,
                                 text_size = 3) {
  colour_by <- match.arg(colour_by)
  domain_order <- match.arg(domain_order)
  bank <- prepare_bank(bank)

  scales <- levels(bank$scale)
  domains <- order_domains(bank, domain_order)

  coverage <- coverage_table(bank)
  coverage <- add_colour_group(coverage, colour_by)
  group_colours <- assign_group_colours(levels(coverage$colour_group), colours)

  # The x axis is discrete, so the count column is simply one more category
  # after the last scale. The scale is stored as text for the same reason.
  count_column <- "Scales\n(n)"
  coverage$column <- as.character(coverage$scale)
  domain_counts <- summarise_domains(bank)
  domain_counts$column <- count_column

  if (is.null(title)) {
    title <- "Which scale covers which content"
  }
  if (is.null(subtitle)) {
    subtitle <- if (length(scales) >= 2) wrap_text(describe_overlap(bank)) else ""
  }
  if (is.null(caption)) {
    caption <- "Rows are content domains, columns are scales."
  }

  plot <- ggplot2::ggplot() +
    ggplot2::geom_point(
      data = coverage,
      mapping = ggplot2::aes(
        x = .data$column, y = .data$domain,
        colour = .data$colour_group, shape = .data$coverage
      ),
      fill = "white", size = 2.8, stroke = 0.9
    ) +
    ggplot2::geom_text(
      data = domain_counts,
      mapping = ggplot2::aes(x = .data$column, y = .data$domain, label = .data$n_scales),
      size = text_size, colour = ink_secondary
    ) +
    ggplot2::scale_x_discrete(limits = c(scales, count_column), position = "top") +
    # rev(): ggplot draws the first level at the bottom, the most widely
    # covered domain belongs at the top.
    ggplot2::scale_y_discrete(limits = rev(domains)) +
    ggplot2::scale_shape_manual(
      values = coverage_shapes, labels = coverage_labels, drop = FALSE
    ) +
    ggplot2::labs(
      title = title, subtitle = subtitle, caption = caption,
      x = NULL, y = NULL
    ) +
    theme_overlap() +
    ggplot2::theme(
      # Horizontal hairlines lead the eye along a row; vertical ones would
      # only add clutter between the columns.
      panel.grid.major.x = ggplot2::element_blank(),
      axis.text.x.top = ggplot2::element_text(face = "bold", vjust = 0)
    )

  if (colour_by == "construct") {
    plot <- plot +
      ggplot2::scale_colour_manual(values = group_colours) +
      ggplot2::guides(
        colour = ggplot2::guide_legend(order = 1, override.aes = list(shape = 19)),
        shape = ggplot2::guide_legend(order = 2, override.aes = list(colour = ink_secondary))
      )
  } else {
    plot <- plot +
      ggplot2::scale_colour_manual(values = group_colours, guide = "none") +
      ggplot2::guides(
        shape = ggplot2::guide_legend(override.aes = list(colour = ink_secondary))
      )
  }

  plot
}


#' Height that suits a coverage matrix
#'
#' The matrix has one row per domain, so its height should grow with the
#' number of domains. Use the result as the `height` when saving the figure.
#'
#' @param bank An item bank, see [as_item_bank()].
#' @param inches_per_domain Height of one row.
#' @param inches_for_text Height reserved for title, legend, column labels and
#'   caption.
#'
#' @return A height in inches.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' suggest_matrix_height(bank)
#' @export
suggest_matrix_height <- function(bank, inches_per_domain = 0.2, inches_for_text = 2.2) {
  bank <- prepare_bank(bank)
  n_domains <- length(unique(bank$domain))
  n_domains * inches_per_domain + inches_for_text
}
