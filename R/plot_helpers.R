# Shared building blocks of the four figures: colours, theme, ordering, labels.
#
# Keeping them in one place is what makes the figures look like one family.

# ---- colours -----------------------------------------------------------------

# Ink and chrome. Text is never drawn in a series colour: several of the series
# colours are too light to read as text on white. The one exception is asked
# for by the user: plot_coverage_radial(colour_scale_names = TRUE).
ink_primary <- "#191919"
ink_secondary <- "#666666"
gridline_colour <- "#e7e7e7"
baseline_colour <- "#c2c2c2"

# Twenty colours in a fixed order. The order matters: neighbouring rings or
# columns of a figure get neighbouring colours, and every pair of neighbours
# stays apart for readers with red-green colour vision deficiency. Do not
# shuffle it.
#
# The first eight are the hues the package started with, so a figure with up
# to eight scales looks as before. The other twelve were added one at a time:
# each is the colour farthest from all colours before it, counting normal
# vision and simulated colour vision deficiency. So the first nine colours are
# the best nine, the first ten the best ten, and so on.
#
# Fork: stopping at eight and switching colour off was the first version. It
# keeps every pair of colours apart, but a figure of nine scales in one colour
# is harder to read than one in nine colours. Twenty colours cannot all be
# told apart at a glance: the twelve added ones are never closer to another
# colour than the closest pair of the first eight, but more pairs are close.
# Position and the direct labels still say which scale is which.
series_colours <- c(
  "#257de0", # blue
  "#f47230", # orange
  "#00b894", # aqua
  "#f2a600", # yellow
  "#ee7fac", # pink
  "#008a17", # green
  "#6a4ce2", # violet
  "#ec4647", # red
  "#910f64", # plum
  "#8cb4fa", # light blue
  "#dc00a5", # magenta
  "#824100", # brown
  "#7800aa", # purple
  "#a55573", # dusty rose
  "#b982ff", # lavender
  "#00d75f", # bright green
  "#aa55c3", # orchid
  "#410ae1", # indigo
  "#14aad2", # cyan
  "#5f4187"  # dark violet
)

# Used for every group when there are more groups than colours.
single_series_colour <- "#3d5a80"

# Used by highlight_scales() for the scales that are not highlighted. Light
# enough to step back, dark enough that hollow points stay visible on white.
background_series_colour <- "#c4c4bf"

# One hue from light to dark, for the Jaccard heat map.
sequential_low <- "#e3effd"
sequential_high <- "#0e3d7e"


#' Assign one colour to each group
#'
#' @param groups The group names, in the order they should receive colours.
#' @param colours Optional colours chosen by the user: a character vector
#'   named with the group names.
#' @return A named character vector of colours, one per group.
#' @noRd
assign_group_colours <- function(groups, colours = NULL) {
  if (!is.null(colours)) {
    missing_groups <- setdiff(groups, names(colours))
    if (length(missing_groups) > 0) {
      stop(
        "`colours` must be a named vector with one colour per group. Missing: ",
        paste(missing_groups, collapse = ", "), ".",
        call. = FALSE
      )
    }
    return(colours[groups])
  }

  # Past twenty groups no palette stays readable. Position and the direct
  # labels already say which scale is which, so colour is switched off instead
  # of recycled. Recycled colours would suggest that two scales belong together.
  if (length(groups) > length(series_colours)) {
    message(
      "More than ", length(series_colours), " groups: all are drawn in one colour. ",
      "Use `colour_by = \"construct\"`, `colours = highlight_scales()` or your ",
      "own `colours` to change this."
    )
    group_colours <- rep(single_series_colour, length(groups))
  } else {
    group_colours <- series_colours[seq_along(groups)]
  }
  names(group_colours) <- groups
  group_colours
}


#' Colour a few scales and draw the others in grey
#'
#' Builds the `colours` argument of [plot_coverage_radial()] and
#' [plot_coverage_matrix()] for a figure that is about some of the scales: the
#' highlighted scales each get a colour, all other scales are drawn in grey.
#'
#' Use it when a figure compares many scales but makes a point about a few of
#' them. The fewer scales are highlighted, the easier their colours are to tell
#' apart: the palette has twenty colours, and its first eight are the most
#' distinct. At most twenty scales can be highlighted. With more than twenty
#' scales and no highlighting, all points are drawn in one colour.
#'
#' @param bank An item bank, see [as_item_bank()].
#' @param scales Names of the scales to highlight. They receive the colours
#'   of the palette in the order in which the scales appear in the bank.
#'
#' @return A named character vector with one colour per scale of the bank.
#'
#' @examples
#' bank <- example_item_bank("depression")
#' colours <- highlight_scales(bank, scales = c("PHQ-9", "BDI"))
#' plot_coverage_radial(bank, colours = colours)
#' @export
highlight_scales <- function(bank, scales) {
  bank <- prepare_bank(bank)
  all_scales <- levels(bank$scale)

  unknown_scales <- setdiff(scales, all_scales)
  if (length(unknown_scales) > 0) {
    stop(
      "These scales are not in the item bank: ",
      paste(unknown_scales, collapse = ", "), ".",
      call. = FALSE
    )
  }
  # Fork: more highlighted scales than colours could reuse the colours. They
  # do not, for the same reason as in assign_group_colours(): the same colour
  # on two scales would suggest that they belong together.
  if (length(unique(scales)) > length(series_colours)) {
    stop(
      "At most ", length(series_colours), " scales can be highlighted.",
      call. = FALSE
    )
  }

  # Colours follow the order of the bank, not the order of `scales`, so that the
  # same selection always gives the same figure.
  highlighted_scales <- all_scales[all_scales %in% scales]

  scale_colours <- rep(background_series_colour, length(all_scales))
  names(scale_colours) <- all_scales
  scale_colours[highlighted_scales] <- series_colours[seq_along(highlighted_scales)]
  scale_colours
}


#' Add the colour group to a coverage table
#'
#' @param coverage A coverage table, see [coverage_table()].
#' @param colour_by `"scale"` or `"construct"`.
#' @return The coverage table with a factor column `colour_group`.
#' @noRd
add_colour_group <- function(coverage, colour_by) {
  if (colour_by == "construct") {
    if (all(is.na(coverage$construct))) {
      stop(
        "`colour_by = \"construct\"` needs a construct column in the item bank.",
        call. = FALSE
      )
    }
    constructs <- coverage$construct
    constructs[is.na(constructs)] <- "No construct"
    coverage$colour_group <- factor(constructs, levels = unique(constructs))
  } else {
    coverage$colour_group <- coverage$scale
  }
  coverage
}


#' Find the colour of the points of each scale
#'
#' Needed to write the name of a scale in the colour of its points. All points
#' of a scale have one colour, because a scale is one colour group (itself, or
#' its construct).
#'
#' @param coverage A coverage table with the column `colour_group`, as
#'   returned by `add_colour_group()`.
#' @param group_colours Named character vector with one colour per colour
#'   group, as returned by `assign_group_colours()`.
#' @return A character vector of colours, named with the scale names.
#' @noRd
find_scale_colours <- function(coverage, group_colours) {
  # Every row of a scale carries the same colour group, so the first row of
  # each scale says which group the scale belongs to.
  is_first_row_of_scale <- !duplicated(coverage$scale)
  scales <- as.character(coverage$scale[is_first_row_of_scale])
  groups <- as.character(coverage$colour_group[is_first_row_of_scale])

  scale_colours <- unname(group_colours[groups])
  names(scale_colours) <- scales
  scale_colours
}


# ---- ordering ------------------------------------------------------------------

#' Put the domains in display order
#'
#' @param bank An item bank.
#' @param domain_order `"frequency"` (most widely covered first), `"data"`
#'   (order of first appearance in the bank) or `"alphabetical"`.
#' @return A character vector of all domains.
#' @noRd
order_domains <- function(bank, domain_order) {
  if (domain_order == "data") {
    return(unique(bank$domain))
  }
  if (domain_order == "alphabetical") {
    return(sort(unique(bank$domain)))
  }
  # summarise_domains() already sorts by number of scales.
  summarise_domains(bank)$domain
}


# ---- text ------------------------------------------------------------------------

#' Write the default subtitle from the headline numbers
#'
#' A subtitle that states the finding is more useful than one that names the
#' variables, so it is built from the data.
#'
#' @param bank An item bank with at least two scales.
#' @return A string.
#' @noRd
describe_overlap <- function(bank) {
  overview <- summarise_overlap(bank)
  # "1 appears", "4 appear": the sentence is read by people.
  verb <- if (overview$n_domains_all_scales == 1) " appears" else " appear"
  paste0(
    overview$n_domains, " content domains across ", overview$n_scales, " scales. ",
    overview$n_domains_all_scales, verb, " in every scale, ",
    overview$n_domains_one_scale, " in only one. ",
    "Mean overlap between two scales (Jaccard index): ",
    format_jaccard(overview$mean_jaccard), "."
  )
}


#' Format a Jaccard index with two decimals
#'
#' @param x A numeric vector.
#' @return A character vector. Missing values become an empty string.
#' @noRd
format_jaccard <- function(x) {
  ifelse(is.na(x), "", formatC(x, format = "f", digits = 2))
}


# The legend labels for the two kinds of coverage, used by both coverage plots.
coverage_labels <- c(
  direct = "Own item for this domain",
  indirect = "Only part of a broader item"
)

# Filled circle for direct, hollow circle for indirect coverage. Shape 21 is
# drawn with a white fill, so the hollow circle hides the gridline behind it.
coverage_shapes <- c(direct = 19, indirect = 21)


# ---- theme ---------------------------------------------------------------------

#' The common look of all figures
#'
#' Title, subtitle and caption form a clear hierarchy and are aligned with the
#' left edge of the figure, not of the panel. Gridlines are hairlines.
#'
#' @param base_size Base font size in points.
#' @return A ggplot2 theme.
#' @noRd
theme_overlap <- function(base_size = 11) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(
        face = "bold", size = base_size * 1.35, colour = ink_primary,
        margin = ggplot2::margin(b = 4)
      ),
      plot.subtitle = ggplot2::element_text(
        size = base_size * 0.95, colour = ink_secondary, lineheight = 1.15,
        margin = ggplot2::margin(b = 10)
      ),
      plot.caption = ggplot2::element_text(
        size = base_size * 0.8, colour = ink_secondary, hjust = 0, lineheight = 1.15,
        margin = ggplot2::margin(t = 10)
      ),
      plot.title.position = "plot",
      plot.caption.position = "plot",
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      plot.margin = ggplot2::margin(14, 16, 12, 16),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major = ggplot2::element_line(colour = gridline_colour, linewidth = 0.3),
      axis.text = ggplot2::element_text(colour = ink_primary),
      axis.title = ggplot2::element_text(colour = ink_secondary, size = base_size * 0.9),
      legend.position = "top",
      legend.justification = "left",
      # Two legends (construct and kind of coverage) are stacked, not put side
      # by side: side by side they ran off the right edge of the matrix.
      legend.box = "vertical",
      legend.box.just = "left",
      legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(colour = ink_secondary, size = base_size * 0.85),
      legend.margin = ggplot2::margin(0, 0, 0, 0),
      legend.box.margin = ggplot2::margin(0, 0, 4, 0),
      legend.key.height = ggplot2::unit(10, "pt")
    )
}


#' Wrap a long sentence so that it fits under a figure
#'
#' @param text A string.
#' @param width Maximum number of characters per line.
#' @return The string with line breaks.
#' @noRd
wrap_text <- function(text, width = 95) {
  paste(strwrap(text, width = width), collapse = "\n")
}
