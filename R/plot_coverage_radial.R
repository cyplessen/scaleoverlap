# The radial coverage plot, after Figure 1 of Fried (2017).
#
# Geometry in one paragraph: every scale is a ring, every domain is a spoke.
# A point where ring and spoke cross means "this scale covers this domain".
# Angles are measured like on a clock: 0 is 12 o'clock and they grow clockwise.
# A wedge around 12 o'clock is left empty. The names of the scales are written
# into that wedge, each on its own ring, so the figure needs no colour legend.

#' Convert a clock angle and a radius to x and y
#'
#' @param radius Distance from the centre.
#' @param angle Angle in radians, clockwise from 12 o'clock.
#' @return A list with `x` and `y`.
#' @noRd
clock_to_xy <- function(radius, angle) {
  list(x = radius * sin(angle), y = radius * cos(angle))
}


#' Radius of the ring of each scale
#'
#' The first scale gets the outermost ring, so the labels in the wedge read
#' top to bottom in the order of the data.
#'
#' @param scales Scale names in display order.
#' @param inner_radius Radius of the innermost ring. The outermost is 1.
#' @return A named numeric vector.
#' @noRd
ring_radii <- function(scales, inner_radius = 0.42) {
  n_scales <- length(scales)
  if (n_scales == 1) {
    radii <- 1
  } else {
    radii <- seq(from = 1, to = inner_radius, length.out = n_scales)
  }
  names(radii) <- scales
  radii
}


#' Half the opening angle of the label wedge at 12 o'clock
#'
#' The wedge must be wide enough for the longest scale name at the radius
#' where that name is written. Text width can only be estimated before the
#' figure is drawn, from the number of characters.
#'
#' @param scales Scale names.
#' @param radii Ring radius of each scale.
#' @param character_width Estimated width of one character in plot units.
#' @return The half angle in radians, between 14 and 50 degrees.
#' @noRd
wedge_half_angle <- function(scales, radii, character_width) {
  # Scale names are drawn in bold, which runs wider than the estimate, so the
  # padding is generous. With 0.03 a name on the innermost of nine rings came
  # within a point's width of its neighbours.
  padding <- 0.05
  half_width_of_label <- nchar(scales) * character_width / 2 + padding

  # A label of half width w, centred at radius r, fits inside a wedge whose
  # half angle is asin(w / r). pmin() guards against w > r for long names.
  needed_half_angle <- asin(pmin(half_width_of_label / radii, 1))

  smallest <- 14 * pi / 180
  largest <- 50 * pi / 180
  min(max(max(needed_half_angle), smallest), largest)
}


#' Angle of the spoke of each domain
#'
#' The domains are spread evenly over the part of the circle the wedge leaves
#' free, clockwise, starting just right of 12 o'clock.
#'
#' @param domains Domain names in display order.
#' @param half_angle Half the opening angle of the wedge, in radians.
#' @return A named numeric vector of angles in radians.
#' @noRd
spoke_angles <- function(domains, half_angle) {
  n_domains <- length(domains)
  available <- 2 * pi - 2 * half_angle
  step <- available / n_domains
  # The half step keeps the first and last spoke off the edge of the wedge.
  angles <- half_angle + (seq_len(n_domains) - 0.5) * step
  names(angles) <- domains
  angles
}


#' Radial plot of which scale covers which content domain
#'
#' Each ring is a scale and each spoke is a content domain. A filled point
#' means the scale has an item of its own for the domain, a hollow point means
#' the domain is only part of a broader item. With the default ordering the
#' domains shared by most scales sit at the start of the circle and the
#' domains found in a single scale at the end, so the amount of shared and
#' idiosyncratic content can be read from the shape of the figure.
#'
#' @param bank An item bank, see [as_item_bank()].
#' @param colour_by Colour the points by `"scale"` or by `"construct"`.
#' @param domain_order Order of the domains around the circle: `"frequency"`
#'   (most widely covered first), `"data"` (order of first appearance in the
#'   bank) or `"alphabetical"`.
#' @param colours Optional named character vector of colours, one per scale
#'   (or per construct). By default a fixed palette of twenty colours is
#'   used, of which the first eight are the most distinct. With more than
#'   twenty scales (or constructs) all points are drawn in one colour.
#'   [highlight_scales()] builds a vector that colours a few scales and draws
#'   the others in grey.
#' @param title,subtitle,caption Text of the figure. `NULL` writes a default
#'   from the data, `""` leaves the element out.
#' @param text_size Size of the domain and scale labels, in millimetres as in
#'   [ggplot2::geom_text()].
#' @param show_mean_overlap If `TRUE`, the mean Jaccard index is printed in
#'   the centre of the figure.
#' @param colour_scale_names If `TRUE`, the name of each scale is written in
#'   the colour of the points on its ring (with `colour_by = "construct"`, in
#'   the colour of its construct). This helps in a figure with many rings,
#'   where a name is hard to follow to its ring by position alone. The
#'   default `FALSE` writes all names in black, which is easier to read: some
#'   colours of the palette are light on white.
#'
#' @return A ggplot object. It is drawn for a square format; save it with
#'   equal width and height, for example
#'   `ggplot2::ggsave("radial.png", width = 9, height = 9.5)`.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' plot_coverage_radial(bank)
#'
#' wellbeing <- example_item_bank("wellbeing")
#' plot_coverage_radial(wellbeing, colour_by = "construct")
#'
#' # Scale names in the colour of their ring
#' plot_coverage_radial(bank, colour_scale_names = TRUE)
#' @export
plot_coverage_radial <- function(bank,
                                 colour_by = c("scale", "construct"),
                                 domain_order = c("frequency", "data", "alphabetical"),
                                 colours = NULL,
                                 title = NULL,
                                 subtitle = NULL,
                                 caption = NULL,
                                 text_size = 2.7,
                                 show_mean_overlap = TRUE,
                                 colour_scale_names = FALSE) {
  colour_by <- match.arg(colour_by)
  domain_order <- match.arg(domain_order)
  bank <- prepare_bank(bank)

  scales <- levels(bank$scale)
  domains <- order_domains(bank, domain_order)
  has_several_scales <- length(scales) >= 2

  # ---- layout: where rings, spokes and labels go ----
  # One character of label text is roughly this wide in plot units. The factor
  # was calibrated on a 9 inch wide figure; it only has to be approximately
  # right, because it sets margins and the wedge width, not positions of data.
  character_width <- 0.0082 * text_size

  radii <- ring_radii(scales)
  half_angle <- wedge_half_angle(scales, radii, character_width)
  angles <- spoke_angles(domains, half_angle)

  # ---- points: one per covered scale-domain combination ----
  coverage <- coverage_table(bank)
  coverage <- add_colour_group(coverage, colour_by)
  position <- clock_to_xy(
    radius = radii[as.character(coverage$scale)],
    angle = angles[coverage$domain]
  )
  coverage$x <- position$x
  coverage$y <- position$y

  group_colours <- assign_group_colours(levels(coverage$colour_group), colours)

  # ---- rings: an arc per scale, open at the wedge ----
  arc_angles <- seq(from = half_angle, to = 2 * pi - half_angle, length.out = 240)
  ring_list <- lapply(scales, function(scale) {
    position <- clock_to_xy(radius = radii[[scale]], angle = arc_angles)
    data.frame(scale = scale, x = position$x, y = position$y)
  })
  rings <- do.call(rbind, ring_list)

  # ---- spokes: a hairline per domain, from the inner to the outer ring ----
  spoke_start <- clock_to_xy(radius = min(radii) - 0.03, angle = angles)
  spoke_end <- clock_to_xy(radius = 1.03, angle = angles)
  spokes <- data.frame(
    x = spoke_start$x, y = spoke_start$y,
    xend = spoke_end$x, yend = spoke_end$y
  )

  # ---- domain labels: written along the spoke, outside the last ring ----
  label_position <- clock_to_xy(radius = 1.06, angle = angles)
  angle_in_degrees <- angles * 180 / pi
  is_right_half <- angle_in_degrees <= 180
  domain_labels <- data.frame(
    label = domains,
    x = label_position$x,
    y = label_position$y,
    # On the left half the text is turned by 180 degrees and right-aligned, so
    # that no label has to be read upside down.
    rotation = ifelse(is_right_half, 90 - angle_in_degrees, 270 - angle_in_degrees),
    hjust = ifelse(is_right_half, 0, 1)
  )

  # ---- scale labels: in the wedge, one on each ring ----
  scale_labels <- data.frame(label = scales, x = 0, y = unname(radii))

  # Fork: the names could always be written in the colour of their ring. They
  # are not, because ink is easier to read (some series colours are light on
  # white) and existing figures must not change. With many rings, though, a
  # name is hard to follow to its ring by position alone, so the user can ask
  # for colour.
  if (colour_scale_names) {
    scale_colours <- find_scale_colours(coverage, group_colours)
    scale_labels$colour <- unname(scale_colours[scales])
  } else {
    scale_labels$colour <- ink_primary
  }

  # ---- limits: room for every domain label where it actually ends ----
  # Fork: the simpler rule, the longest label on all four sides, left an empty
  # band above the circle whenever the long labels sat at the bottom.
  label_length <- nchar(domains) * character_width
  label_end <- clock_to_xy(radius = 1.06 + label_length + 0.04, angle = angles)
  # Left and right share one limit, so the wedge with the scale names stays in
  # the middle of the figure. 1.05 is the outer ring plus the end of a spoke.
  x_limit <- max(abs(label_end$x), 1.05)
  y_limits <- range(c(label_end$y, -1.05, 1.05))

  # ---- text ----
  if (is.null(title)) {
    title <- "Which scale covers which content"
  }
  if (is.null(subtitle)) {
    subtitle <- if (has_several_scales) wrap_text(describe_overlap(bank)) else ""
  }
  if (is.null(caption)) {
    caption <- wrap_text(paste0(
      "Each ring is a scale, each spoke a content domain. ",
      "Domains are ordered clockwise from the most to the least widely covered."
    ))
  }

  # ---- draw ----
  plot <- ggplot2::ggplot() +
    ggplot2::geom_segment(
      data = spokes,
      mapping = ggplot2::aes(x = .data$x, y = .data$y, xend = .data$xend, yend = .data$yend),
      colour = gridline_colour, linewidth = 0.3
    ) +
    ggplot2::geom_path(
      data = rings,
      mapping = ggplot2::aes(x = .data$x, y = .data$y, group = .data$scale),
      colour = gridline_colour, linewidth = 0.3
    ) +
    ggplot2::geom_point(
      data = coverage,
      mapping = ggplot2::aes(
        x = .data$x, y = .data$y,
        colour = .data$colour_group, shape = .data$coverage
      ),
      fill = "white", size = 2.3, stroke = 0.9
    ) +
    ggplot2::geom_text(
      data = domain_labels,
      mapping = ggplot2::aes(
        x = .data$x, y = .data$y, label = .data$label,
        angle = .data$rotation, hjust = .data$hjust
      ),
      size = text_size, colour = ink_primary
    ) +
    ggplot2::geom_text(
      data = scale_labels,
      mapping = ggplot2::aes(x = .data$x, y = .data$y, label = .data$label),
      # The colours are set outside aes(), one per name: they are final
      # colours and must stay out of the colour scale of the points.
      size = text_size, colour = scale_labels$colour, fontface = "bold"
    ) +
    ggplot2::scale_shape_manual(
      values = coverage_shapes, labels = coverage_labels, drop = FALSE
    ) +
    ggplot2::coord_fixed(
      xlim = c(-x_limit, x_limit), ylim = y_limits,
      expand = FALSE, clip = "off"
    ) +
    ggplot2::labs(
      title = title, subtitle = subtitle, caption = caption,
      x = NULL, y = NULL
    ) +
    theme_overlap() +
    ggplot2::theme(
      panel.grid.major = ggplot2::element_blank(),
      axis.text = ggplot2::element_blank()
    )

  # The colour legend is only needed when colour means something the ring
  # labels do not already say, that is, when points are coloured by construct.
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

  # ---- headline number in the centre ----
  if (show_mean_overlap && has_several_scales) {
    mean_overlap <- summarise_overlap(bank)$mean_jaccard
    plot <- plot +
      ggplot2::annotate(
        "text", x = 0, y = 0.035, label = format_jaccard(mean_overlap),
        size = text_size * 2.6, fontface = "bold", colour = ink_primary, vjust = 0
      ) +
      ggplot2::annotate(
        "text", x = 0, y = -0.02, label = "mean overlap\n(Jaccard index)",
        size = text_size * 0.95, colour = ink_secondary, vjust = 1, lineheight = 0.95
      )
  }

  plot
}
