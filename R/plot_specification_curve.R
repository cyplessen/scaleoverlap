# The specification curve of a multiverse of content overlap.
#
# Top: one point per specification, sorted from the lowest to the highest
# overlap. Below: the choices that made each specification, one row per
# value of a choice, so that a reader sees which choices push the overlap up
# or down (Simonsohn, Simmons and Nelson, 2020).
#
# Both parts are drawn in one panel on one y axis. The curve keeps the values
# of the metric; the rows of choices sit below the curve, at positions this
# file computes, and the axis labels name them. Drawing it as one ggplot
# needs no further package for combining plots and leaves a ggplot object
# that can be changed like any other.
#
# plot_multiverse_summary() draws the curves of all metrics of a multiverse,
# one small panel each, with the median over specifications and the interval
# of summarise_multiverse(). It has no rows of choices; it answers whether
# the conclusion holds under every metric.

#' Specification curve of a multiverse of content overlap
#'
#' Draws the overlap of every specification of [multiverse_overlap()],
#' sorted from the lowest to the highest, with the choices that made each
#' specification underneath. The main specification (the first value of
#' every choice) is marked.
#'
#' One curve shows one metric. The metrics are on different scales (see
#' [overlap_pairs()]), so specifications with different metrics are not
#' sorted on one curve; draw one curve per metric instead, or all metrics
#' side by side with [plot_multiverse_summary()]. Choices with a single
#' value in the multiverse are left out of the rows underneath, because
#' they do not separate any specifications.
#'
#' A grey band holds the middle `interval` of the specifications and a line
#' marks their median, the numbers of [summarise_multiverse()].
#'
#' @param multiverse The result of [multiverse_overlap()].
#' @param metric The metric to draw. `NULL` (the default) takes the first
#'   metric of the multiverse, with a message if there are others.
#' @param threshold Optional: a value set in advance, below which the
#'   overlap counts as low (or above which as high). Drawn as a dashed line;
#'   the subtitle says how many specifications lie below it.
#' @param interval Share of specifications in the grey band, see
#'   [summarise_multiverse()]. Default 0.9. `NULL` draws neither band nor
#'   median.
#' @param title,subtitle,caption Text of the figure. `NULL` gives a default.
#' @param text_size Size of the text in the panel, in ggplot2 units.
#'
#' @return A ggplot object.
#'
#' @references Simonsohn, U., Simmons, J. P., & Nelson, L. D. (2020).
#'   Specification curve analysis. *Nature Human Behaviour*, 4, 1208-1214.
#'   \doi{10.1038/s41562-020-0912-z}
#'
#' @examples
#' bank <- example_item_bank("depression")
#'
#' # A made-up second coder, who moves all items on fatigue to energy loss,
#' # and a coarser level that groups the sleep symptoms into one theme.
#' second_coder <- bank
#' second_coder$domain[second_coder$domain == "Fatigue"] <- "Energy loss"
#' theme_bank <- bank
#' sleep <- c("Early insomnia", "Middle insomnia", "Late insomnia", "Hypersomnia")
#' theme_bank$domain[theme_bank$domain %in% sleep] <- "Sleep"
#'
#' multiverse <- multiverse_overlap(
#'   codings = list(
#'     domain = list(first = bank, second = second_coder),
#'     theme = list(first = theme_bank)
#'   ),
#'   direct_only = c(FALSE, TRUE),
#'   aggregation = c("mean", "median")
#' )
#' plot_specification_curve(multiverse, threshold = 0.5)
#' @export
plot_specification_curve <- function(multiverse,
                                     metric = NULL,
                                     threshold = NULL,
                                     interval = 0.9,
                                     title = NULL,
                                     subtitle = NULL,
                                     caption = NULL,
                                     text_size = 3.2) {
  specifications <- check_multiverse(multiverse)$specifications
  metric <- choose_curve_metric(specifications, metric)
  if (!is.null(threshold) && (!is.numeric(threshold) || length(threshold) != 1)) {
    stop("`threshold` must be one number.", call. = FALSE)
  }
  if (!is.null(interval)) {
    check_interval(interval)
  }

  of_metric <- specifications[as.character(specifications$metric) == metric, ]
  # The main specification is the first of the metric: every other choice
  # at its first value (see multiverse_overlap()).
  main_id <- min(of_metric$specification_id)

  curve <- of_metric[!is.na(of_metric$overlap), ]
  if (nrow(curve) == 0) {
    stop("No specification of the metric `", metric, "` has a value.", call. = FALSE)
  }
  curve <- curve[order(curve$overlap, curve$specification_id), ]
  curve$rank <- seq_len(nrow(curve))
  curve$is_main <- curve$specification_id == main_id
  n_curve <- nrow(curve)
  ensemble <- if (is.null(interval)) NULL else compute_ensemble(curve$overlap, interval)

  # ---- where everything goes on the y axis ----
  curve_values <- c(curve$overlap, threshold)
  curve_bottom <- min(curve_values)
  curve_top <- max(curve_values)
  curve_height <- curve_top - curve_bottom
  # A flat curve still needs room, or the rows below would sit on top of it.
  if (curve_height == 0) {
    curve_height <- max(abs(curve_top), 1) * 0.2
  }
  row_step <- curve_height / 10

  choice_rows <- lay_out_choice_rows(
    curve = curve,
    top = curve_bottom - 2 * row_step,
    row_step = row_step
  )
  choice_points <- place_choice_points(curve, choice_rows)
  separator_y <- curve_bottom - row_step

  # Ticks of the curve: rounded values inside its range only, so that no
  # number is printed next to a row of choices.
  curve_breaks <- pretty(c(curve_bottom, curve_top), n = 4)
  curve_breaks <- curve_breaks[curve_breaks >= curve_bottom - row_step / 2 &
    curve_breaks <= curve_top + row_step / 2]
  digits <- choose_digits(metric)
  curve_labels <- format_overlap(curve_breaks, digits)

  # ---- text ----
  metric_label <- overlap_metric_labels[[metric]]
  aggregations <- unique(as.character(curve$aggregation))
  summary_word <- if (length(aggregations) == 1) {
    capitalise_first(aggregations)
  } else {
    "Mean or median"
  }
  main_value <- curve$overlap[curve$is_main]
  if (is.null(title)) {
    title <- "Overlap under every specification"
  }
  if (is.null(subtitle)) {
    subtitle_text <- paste0(
      summary_word, " ", metric_label, " over the pairs of scales, under ",
      n_curve, " specifications: from ",
      format_overlap(min(curve$overlap), digits), " to ",
      format_overlap(max(curve$overlap), digits), "."
    )
    if (length(main_value) == 1) {
      subtitle_text <- paste0(
        subtitle_text, " Main specification: ",
        format_overlap(main_value, digits), "."
      )
    }
    if (!is.null(ensemble)) {
      subtitle_text <- paste0(
        subtitle_text, " Median over specifications: ",
        format_overlap(ensemble$median, digits),
        "; middle ", round(100 * interval), "%: ",
        format_overlap(ensemble$lower, digits), " to ",
        format_overlap(ensemble$upper, digits), "."
      )
    }
    if (!is.null(threshold)) {
      n_below <- sum(curve$overlap < threshold)
      subtitle_text <- paste0(
        subtitle_text, " ", n_below, " of ", n_curve, " (",
        round(100 * n_below / n_curve), "%) lie below ",
        format(threshold), " (dashed line)."
      )
    }
    subtitle <- wrap_text(subtitle_text)
  }
  if (is.null(caption)) {
    caption_text <- paste0(
      "Each column is one specification. The squares below a point show the ",
      "choices that made it. Larger point and darker squares: the main ",
      "specification, every choice at its first value."
    )
    if (!is.null(ensemble)) {
      caption_text <- paste0(
        caption_text, " Grey band: the middle ", round(100 * interval),
        "% of the specifications; grey line: their median."
      )
    }
    caption <- wrap_text(caption_text)
  }

  # ---- the figure ----
  main_rank <- curve$rank[curve$is_main]
  plot <- ggplot2::ggplot()

  # A faint column through the main specification, so that its choices can
  # be read off below.
  if (length(main_rank) == 1) {
    plot <- plot + ggplot2::annotate(
      "rect",
      xmin = main_rank - 0.5, xmax = main_rank + 0.5,
      ymin = -Inf, ymax = Inf,
      fill = "#f1f1ee", colour = NA
    )
  }

  # The band and the median come after the column of the main specification
  # (the band is see-through, so the column shows through it) and before the
  # points, which are drawn on top.
  if (!is.null(ensemble)) {
    plot <- plot +
      ggplot2::annotate(
        "rect",
        xmin = 0.5, xmax = n_curve + 0.5,
        ymin = ensemble$lower, ymax = ensemble$upper,
        fill = ensemble_band_colour, alpha = 0.55, colour = NA
      ) +
      ggplot2::annotate(
        "segment",
        x = 0.5, xend = n_curve + 0.5, y = ensemble$median, yend = ensemble$median,
        colour = ink_secondary, linewidth = 0.4
      )
  }

  plot <- plot +
    ggplot2::annotate(
      "segment",
      x = 0.5, xend = n_curve + 0.5, y = separator_y, yend = separator_y,
      colour = baseline_colour, linewidth = 0.4
    )

  if (!is.null(threshold)) {
    plot <- plot + ggplot2::annotate(
      "segment",
      x = 0.5, xend = n_curve + 0.5, y = threshold, yend = threshold,
      colour = ink_secondary, linewidth = 0.4, linetype = "dashed"
    )
  }

  plot <- plot +
    ggplot2::geom_point(
      data = curve[!curve$is_main, ],
      mapping = ggplot2::aes(x = .data$rank, y = .data$overlap),
      colour = single_series_colour, size = 1.3
    ) +
    ggplot2::geom_point(
      data = choice_points[!choice_points$is_main, ],
      mapping = ggplot2::aes(x = .data$rank, y = .data$y),
      colour = "#9c9c9c", shape = 15, size = 1.1
    ) +
    ggplot2::geom_point(
      data = choice_points[choice_points$is_main, ],
      mapping = ggplot2::aes(x = .data$rank, y = .data$y),
      colour = ink_primary, shape = 15, size = 1.6
    )

  if (length(main_rank) == 1) {
    # The label goes to the side with more room: up and to the left when the
    # main specification is in the upper half of the curve (the points to its
    # left are lower), down and to the right otherwise. It is black: text is
    # never drawn in a series colour.
    label_on_left <- main_rank > n_curve / 2
    label_y <- if (label_on_left) main_value + row_step else main_value - row_step
    plot <- plot +
      ggplot2::geom_point(
        data = curve[curve$is_main, ],
        mapping = ggplot2::aes(x = .data$rank, y = .data$overlap),
        colour = single_series_colour, size = 3
      ) +
      ggplot2::annotate(
        "text",
        x = if (label_on_left) main_rank - 0.5 else main_rank + 0.5,
        y = label_y,
        label = "Main specification",
        hjust = if (label_on_left) 1 else 0,
        size = text_size, colour = ink_primary
      )
  }

  plot +
    ggplot2::scale_x_continuous(
      name = paste0("Specifications, from the lowest to the highest overlap (", n_curve, ")"),
      breaks = NULL,
      expand = ggplot2::expansion(add = 0.5)
    ) +
    ggplot2::scale_y_continuous(
      name = NULL,
      breaks = c(curve_breaks, choice_rows$y),
      labels = c(curve_labels, choice_rows$label),
      expand = ggplot2::expansion(mult = c(0.02, 0.05))
    ) +
    ggplot2::labs(title = title, subtitle = subtitle, caption = caption) +
    theme_overlap() +
    ggplot2::theme(
      panel.grid.major.x = ggplot2::element_blank(),
      axis.text.y = ggplot2::element_text(colour = ink_primary, size = 9)
    )
}


#' All metrics of a multiverse side by side
#'
#' One small panel per metric: the specifications of that metric sorted from
#' the lowest to the highest overlap, a grey band for the middle `interval`
#' of them, a line at their median and a larger point for the main
#' specification. Each panel has its own axis, because the metrics are on
#' different scales (see [overlap_pairs()]): the figure answers whether a
#' conclusion holds under every metric, not which metric gives the highest
#' number.
#'
#' For the choices behind the points of one metric, draw its curve with
#' [plot_specification_curve()]. The numbers in the panels are those of
#' [summarise_multiverse()].
#'
#' @param multiverse The result of [multiverse_overlap()].
#' @param interval Share of specifications in the grey band. Default 0.9.
#' @param title,subtitle,caption Text of the figure. `NULL` gives a default.
#' @param text_size Size of the text in the panels, in ggplot2 units.
#'
#' @return A ggplot object.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' multiverse <- multiverse_overlap(
#'   codings = bank,
#'   metrics = c("jaccard", "dice", "overlap_coefficient",
#'               "weighted_jaccard", "chance_z"),
#'   direct_only = c(FALSE, TRUE),
#'   aggregation = c("mean", "median")
#' )
#' plot_multiverse_summary(multiverse)
#' @export
plot_multiverse_summary <- function(multiverse,
                                    interval = 0.9,
                                    title = NULL,
                                    subtitle = NULL,
                                    caption = NULL,
                                    text_size = 3.1) {
  multiverse <- check_multiverse(multiverse)
  check_interval(interval)
  specifications <- multiverse$specifications
  ensembles <- summarise_multiverse(multiverse, interval = interval)
  metrics <- as.character(ensembles$metric)

  # The panels follow the order in which the metrics were given, and carry
  # their names in words, as titles: with a capital letter.
  panel_levels <- capitalise_first(unname(overlap_metric_labels[metrics]))

  # Sort the specifications within each metric.
  curves <- vector("list", length(metrics))
  for (index in seq_along(metrics)) {
    metric <- metrics[index]
    of_metric <- specifications[as.character(specifications$metric) == metric, ]
    main_id <- min(of_metric$specification_id)
    of_metric <- of_metric[!is.na(of_metric$overlap), ]
    of_metric <- of_metric[order(of_metric$overlap, of_metric$specification_id), ]
    curves[[index]] <- data.frame(
      panel = panel_levels[index],
      rank = seq_len(nrow(of_metric)),
      overlap = of_metric$overlap,
      is_main = of_metric$specification_id == main_id,
      stringsAsFactors = FALSE
    )
  }
  curves <- do.call(rbind, curves)
  curves$panel <- factor(curves$panel, levels = panel_levels)
  n_largest <- max(curves$rank)

  # One line of text per panel, above its highest point, in the room that
  # the axis leaves at the top.
  labels <- data.frame(
    panel = factor(panel_levels, levels = panel_levels),
    x = 0.5,
    y = NA_real_,
    label = NA_character_,
    stringsAsFactors = FALSE
  )
  for (index in seq_along(metrics)) {
    digits <- choose_digits(metrics[index])
    format_value <- function(value) format_overlap(value, digits)
    labels$y[index] <- max(curves$overlap[curves$panel == panel_levels[index]])
    labels$label[index] <- paste0(
      "Main specification ", format_value(ensembles$main[index]),
      " (above ", round(100 * ensembles$main_percentile[index]), "% of them); ",
      "median ", format_value(ensembles$median[index]),
      "; middle ", round(100 * interval), "%: ",
      format_value(ensembles$lower[index]), " to ",
      format_value(ensembles$upper[index])
    )
  }
  bands <- data.frame(
    panel = factor(panel_levels, levels = panel_levels),
    lower = ensembles$lower,
    upper = ensembles$upper,
    median = ensembles$median
  )

  if (is.null(title)) {
    title <- "Overlap under every specification, for each metric"
  }
  if (is.null(subtitle)) {
    n_scales <- if (is.null(multiverse$scales)) NULL else length(multiverse$scales)
    subtitle <- wrap_text(paste0(
      "Each panel is one metric, its ",
      if (length(unique(ensembles$n_specifications)) == 1) {
        paste0(ensembles$n_specifications[1], " ")
      } else {
        ""
      },
      "specifications sorted from the lowest to the highest overlap",
      if (is.null(n_scales)) "" else paste0(" of the ", n_scales, " scales"),
      ". The metrics are on different scales, so each panel has its own axis."
    ))
  }
  if (is.null(caption)) {
    caption <- wrap_text(paste0(
      "Larger point: the main specification, every choice at its first value. ",
      "Grey band: the middle ", round(100 * interval), "% of the specifications; ",
      "grey line: their median. \"Above x%\" says where the main ",
      "specification falls among the specifications of its metric."
    ))
  }

  ggplot2::ggplot() +
    ggplot2::geom_rect(
      data = bands,
      mapping = ggplot2::aes(
        xmin = 0.5, xmax = n_largest + 0.5,
        ymin = .data$lower, ymax = .data$upper
      ),
      fill = ensemble_band_colour, alpha = 0.55, colour = NA
    ) +
    ggplot2::geom_segment(
      data = bands,
      mapping = ggplot2::aes(
        x = 0.5, xend = n_largest + 0.5,
        y = .data$median, yend = .data$median
      ),
      colour = ink_secondary, linewidth = 0.4
    ) +
    ggplot2::geom_point(
      data = curves[!curves$is_main, ],
      mapping = ggplot2::aes(x = .data$rank, y = .data$overlap),
      colour = single_series_colour, size = 1.2
    ) +
    ggplot2::geom_point(
      data = curves[curves$is_main, ],
      mapping = ggplot2::aes(x = .data$rank, y = .data$overlap),
      colour = single_series_colour, size = 3
    ) +
    ggplot2::geom_text(
      data = labels,
      mapping = ggplot2::aes(x = .data$x, y = .data$y, label = .data$label),
      hjust = 0, vjust = -0.6, size = text_size, colour = ink_primary
    ) +
    ggplot2::facet_wrap(ggplot2::vars(.data$panel), ncol = 1, scales = "free_y") +
    ggplot2::scale_x_continuous(
      name = "Specifications of each metric, from the lowest to the highest overlap",
      breaks = NULL,
      expand = ggplot2::expansion(add = 0.5)
    ) +
    ggplot2::scale_y_continuous(
      name = NULL,
      breaks = scales_pretty_breaks,
      # Room above the highest point for the line of text.
      expand = ggplot2::expansion(mult = c(0.08, 0.3))
    ) +
    ggplot2::labs(title = title, subtitle = subtitle, caption = caption) +
    theme_overlap() +
    ggplot2::theme(
      panel.grid.major.x = ggplot2::element_blank(),
      strip.text = ggplot2::element_text(
        colour = ink_primary, face = "bold", hjust = 0, size = 10
      ),
      panel.spacing.y = ggplot2::unit(10, "pt")
    )
}


# ---- internal helpers --------------------------------------------------------


# A light grey for the band of the middle specifications; drawn see-through,
# so that the column of the main specification shows through it.
ensemble_band_colour <- "#cfcfc8"


#' Digits for the values of a metric
#'
#' @param metric The name of a metric.
#' @return 1 for the chance-corrected z, whose values reach beyond 1; 2 for
#'   the metrics between 0 and 1.
#' @noRd
choose_digits <- function(metric) {
  if (metric == "chance_z") 1 else 2
}


#' Write the first letter of a text as a capital
#'
#' @param text A character vector.
#' @return The same text with a capital first letter.
#' @noRd
capitalise_first <- function(text) {
  paste0(toupper(substr(text, 1, 1)), substring(text, 2))
}


#' Three or four rounded breaks inside the range of a panel
#'
#' @param limits The limits of the axis.
#' @return A numeric vector of breaks.
#' @noRd
scales_pretty_breaks <- function(limits) {
  breaks <- pretty(limits, n = 4)
  inside <- breaks[breaks >= limits[1] & breaks <= limits[2]]
  # A narrow range can leave a single break inside, and one tick does not
  # say how far apart the values are.
  if (length(inside) < 2) {
    breaks <- pretty(limits, n = 8)
    inside <- breaks[breaks >= limits[1] & breaks <= limits[2]]
  }
  inside
}


#' Write a value of a metric with a fixed number of digits
#'
#' @param value Numbers.
#' @param digits Digits after the point.
#' @return Text. A value that rounds to zero is written without a minus
#'   sign ("0.0", not "-0.0").
#' @noRd
format_overlap <- function(value, digits) {
  rounded <- round(value, digits)
  rounded[!is.na(rounded) & rounded == 0] <- 0
  formatC(rounded, format = "f", digits = digits)
}

#' Pick the metric of the curve
#'
#' @param specifications The table of specifications.
#' @param metric The metric asked for, or `NULL`.
#' @return The name of one metric.
#' @noRd
choose_curve_metric <- function(specifications, metric) {
  metrics_present <- unique(as.character(specifications$metric))
  if (is.null(metric)) {
    metric <- metrics_present[1]
    if (length(metrics_present) > 1) {
      message(
        "The multiverse holds ", length(metrics_present), " metrics, which are ",
        "on different scales. Drawing the curve of `", metric, "`; choose ",
        "another with `metric`."
      )
    }
    return(metric)
  }
  if (length(metric) != 1 || !metric %in% metrics_present) {
    stop(
      "`metric` must be one of the metrics of the multiverse: ",
      paste(metrics_present, collapse = ", "), ".",
      call. = FALSE
    )
  }
  metric
}


#' Lay out the rows of choices under the curve
#'
#' One row per value of every choice that takes more than one value among
#' the specifications drawn. Choices follow the order of
#' `multiverse_dimensions`, values the order in which they were given. A
#' small gap separates one choice from the next.
#'
#' @param curve The specifications of the curve.
#' @param top The y position of the first row.
#' @param row_step The distance between two rows.
#' @return A data frame with `dimension`, `value` (as text), `label` (what
#'   the axis shows) and `y`, one row per row of the figure.
#' @noRd
lay_out_choice_rows <- function(curve, top, row_step) {
  rows <- data.frame(
    dimension = character(0), value = character(0),
    label = character(0), y = numeric(0),
    stringsAsFactors = FALSE
  )
  next_y <- top
  for (dimension in names(multiverse_dimensions)) {
    # The metric is the same along one curve.
    if (dimension == "metric") {
      next
    }
    values <- unique(curve[[dimension]][order(curve$specification_id)])
    if (is.factor(values)) {
      values <- levels(values)[levels(values) %in% as.character(values)]
    }
    if (length(values) < 2) {
      next
    }
    for (value in values) {
      label <- paste0(
        multiverse_dimensions[[dimension]], ": ",
        describe_choice(dimension, value)
      )
      rows <- rbind(rows, data.frame(
        dimension = dimension,
        value = as.character(value),
        label = label,
        y = next_y,
        stringsAsFactors = FALSE
      ))
      next_y <- next_y - row_step
    }
    next_y <- next_y - row_step * 0.6
  }
  rows
}


#' Place one square per specification and choice
#'
#' @param curve The specifications of the curve, with `rank` and `is_main`.
#' @param choice_rows The rows from lay_out_choice_rows().
#' @return A data frame with `rank`, `y` and `is_main`.
#' @noRd
place_choice_points <- function(curve, choice_rows) {
  points <- data.frame(rank = integer(0), y = numeric(0), is_main = logical(0))
  for (dimension in unique(choice_rows$dimension)) {
    rows_of_dimension <- choice_rows[choice_rows$dimension == dimension, ]
    value_of_specification <- as.character(curve[[dimension]])
    y <- rows_of_dimension$y[match(value_of_specification, rows_of_dimension$value)]
    points <- rbind(points, data.frame(
      rank = curve$rank,
      y = y,
      is_main = curve$is_main
    ))
  }
  points
}
