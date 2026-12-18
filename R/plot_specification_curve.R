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

#' Specification curve of a multiverse of content overlap
#'
#' Draws the overlap of every specification of [multiverse_overlap()],
#' sorted from the lowest to the highest, with the choices that made each
#' specification underneath. The main specification (the first value of
#' every choice) is marked.
#'
#' One curve shows one metric. The metrics are on different scales (see
#' [overlap_pairs()]), so specifications with different metrics are not
#' sorted on one curve; draw one curve per metric instead. Choices with a
#' single value in the multiverse are left out of the rows underneath,
#' because they do not separate any specifications.
#'
#' @param multiverse The result of [multiverse_overlap()].
#' @param metric The metric to draw. `NULL` (the default) takes the first
#'   metric of the multiverse, with a message if there are others.
#' @param threshold Optional: a value set in advance, below which the
#'   overlap counts as low (or above which as high). Drawn as a dashed line;
#'   the subtitle says how many specifications lie below it.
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
#' scales <- levels(bank$scale)
#'
#' # Leave each scale out in turn, next to the set of all scales.
#' scale_sets <- list(all = scales)
#' for (scale in scales) {
#'   scale_sets[[paste("without", scale)]] <- setdiff(scales, scale)
#' }
#'
#' multiverse <- multiverse_overlap(
#'   codings = bank,
#'   scale_sets = scale_sets,
#'   direct_only = c(FALSE, TRUE),
#'   aggregation = c("mean", "median")
#' )
#' plot_specification_curve(multiverse, threshold = 0.5)
#' @export
plot_specification_curve <- function(multiverse,
                                     metric = NULL,
                                     threshold = NULL,
                                     title = NULL,
                                     subtitle = NULL,
                                     caption = NULL,
                                     text_size = 3.2) {
  specifications <- check_multiverse(multiverse)$specifications
  metric <- choose_curve_metric(specifications, metric)
  if (!is.null(threshold) && (!is.numeric(threshold) || length(threshold) != 1)) {
    stop("`threshold` must be one number.", call. = FALSE)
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
  digits <- if (metric == "chance_z") 1 else 2
  curve_labels <- formatC(curve_breaks, format = "f", digits = digits)

  # ---- text ----
  metric_label <- overlap_metric_labels[[metric]]
  aggregations <- unique(as.character(curve$aggregation))
  summary_word <- if (length(aggregations) == 1) {
    paste0(toupper(substr(aggregations, 1, 1)), substring(aggregations, 2))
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
      formatC(min(curve$overlap), format = "f", digits = digits), " to ",
      formatC(max(curve$overlap), format = "f", digits = digits), "."
    )
    if (length(main_value) == 1) {
      subtitle_text <- paste0(
        subtitle_text, " Main specification: ",
        formatC(main_value, format = "f", digits = digits), "."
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
    caption <- wrap_text(paste0(
      "Each column is one specification. The squares below a point show the ",
      "choices that made it. Larger point and darker squares: the main ",
      "specification, every choice at its first value."
    ))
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


# ---- internal helpers --------------------------------------------------------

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
