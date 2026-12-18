# Purpose: draw every figure of the package for both example item banks.
# Inputs:  the package source (loaded with pkgload) and its example CSV files.
# Outputs: PNG files in man/figures/, which the README shows.
# Run:     Rscript dev/render_figures.R   (from the package root)
#
# This script is the quickest way to look at the figures after a change.

pkgload::load_all(".", quiet = TRUE)

output_folder <- file.path("man", "figures")
dir.create(output_folder, recursive = TRUE, showWarnings = FALSE)

# One function saves all figures, so size and resolution are set in one place.
save_figure <- function(figure, file_name, width, height) {
  ggplot2::ggsave(
    filename = file.path(output_folder, file_name),
    plot = figure,
    width = width,
    height = height,
    dpi = 200,
    bg = "white"
  )
  message("Saved ", file_name)
}

depression <- example_item_bank("depression")
wellbeing <- example_item_bank("wellbeing")

# ---- depression: all scales target one construct, colour marks the scale ----
save_figure(plot_coverage_radial(depression), "depression_radial.png", width = 9, height = 9.6)
save_figure(
  plot_coverage_matrix(depression), "depression_matrix.png",
  width = 8, height = suggest_matrix_height(depression)
)
save_figure(plot_jaccard_heatmap(depression), "depression_heatmap.png", width = 7.5, height = 7)
save_figure(plot_scale_overlap(depression), "depression_scale_overlap.png", width = 8, height = 5.5)

# ---- wellbeing: scales target different constructs, colour marks the construct ----
save_figure(
  plot_coverage_radial(wellbeing, colour_by = "construct"), "wellbeing_radial.png",
  width = 9, height = 9.6
)
save_figure(
  plot_coverage_matrix(wellbeing, colour_by = "construct"), "wellbeing_matrix.png",
  width = 8, height = suggest_matrix_height(wellbeing)
)
save_figure(plot_jaccard_heatmap(wellbeing), "wellbeing_heatmap.png", width = 7.5, height = 7)
save_figure(plot_scale_overlap(wellbeing), "wellbeing_scale_overlap.png", width = 8, height = 5.5)

# ---- a new item pool against the established scales ----
# Nine scales: the item pool gets the ninth colour of the palette.
with_llm_pool <- rbind(depression, example_item_bank("depression_llm"))
save_figure(plot_coverage_radial(with_llm_pool), "depression_llm_radial.png", width = 9, height = 9.6)

# ---- the two figures of the embedding check ----
# The check needs Python, which the check workflow does not have, so the
# embeddings were made once by dev/make_example_embeddings.R and are read
# here. They are embeddings of the short content labels of the example banks,
# not of the wording of the items, so the figures show what the check looks
# like and are no test of the coding. The README says so under the figures.
example_embeddings <- readRDS(file.path("dev", "example_embeddings", "all-mpnet-base-v2.rds"))

depression_check <- check_embedding(depression, example_embeddings$items)
save_figure(
  plot_overlap_against_wording(depression_check$scale_pairs),
  "depression_overlap_wording.png",
  width = 9, height = 6
)

wellbeing_pairs <- label_content_pairs(wellbeing, example_embeddings$items, example_embeddings$labels)
save_figure(
  plot_label_against_content(wellbeing_pairs),
  "wellbeing_label_content.png",
  width = 9, height = 7
)

# ---- the workflow of the package, for the top of the README ----

#' Draw the workflow of the package as boxes and arrows
#'
#' Drawn with ggplot2, like the diagram of the embedding article, so that it
#' needs no other package and is redrawn with the other figures. Each box has
#' a title (what the step does), the functions of the step in a monospaced
#' font, and a note in grey. All positions are in millimetres, so that the
#' sizes of the text (also in millimetres) and of the boxes can be set
#' against each other; the height of each box follows from its lines of text.
#'
#' @return A list: the ggplot object (`figure`) and its width and height in
#'   inches (`width`, `height`), for ggsave().
draw_workflow_diagram <- function() {
  # Sizes of the text and the space it takes, in millimetres.
  title_size <- 3.7
  functions_size <- 3.1
  note_size <- 2.9
  line_spacing <- 1.1
  padding <- 2.5
  gap_inside <- 1.2
  # grid sets lines of text about 1.2 font sizes apart before line_spacing
  # applies, so a line of text of size s takes s * 1.2 * line_spacing.
  line_height <- function(size) size * 1.2 * line_spacing

  boxes <- data.frame(
    id = c("bank", "overlap", "embed", "figures", "check", "labels"),
    row = c(1, 2, 2, 3, 3, 3),
    title = c(
      "Item bank",
      "Overlap in numbers",
      "Embeddings: a language model reads the wording",
      "Figures of the overlap",
      "Coding against wording",
      "Labels against content"
    ),
    functions = c(
      "read_item_bank()  as_item_bank()  example_item_bank()",
      "coverage_table()\njaccard_pairs()\nsummarise_overlap()",
      "embed_items()  embed_labels()",
      "plot_coverage_radial()\nplot_coverage_matrix()\nplot_jaccard_heatmap()\nplot_scale_overlap()\nrun_overlap_app()",
      "check_embedding()\nplot_overlap_against_wording()",
      "label_content_pairs()\nplot_label_against_content()"
    ),
    note = c(
      "one row per item and content domain; optional wording and construct",
      "which scale covers which domain,\nJaccard index of every pair",
      "a sentence-embedding model, run from R through reticulate,\non your computer: nothing is sent anywhere",
      "the last one opens the same\nin a point-and-click app",
      "does the coding follow the wording?\nFor any bank; the figure to use\nwhen all scales share one label",
      "do the names match the content?\nNeeds scales with different labels\n(jingle and jangle)"
    )
  )
  count_lines <- function(text) lengths(strsplit(text, "\n", fixed = TRUE))
  boxes$content_height <- padding + line_height(title_size) + gap_inside +
    count_lines(boxes$functions) * line_height(functions_size) + gap_inside +
    count_lines(boxes$note) * line_height(note_size) + padding

  # Three columns of equal width. The bank sits in the middle of the top row,
  # the embeddings span the two right columns, because both checks use them.
  figure_width <- 190.5
  margin <- 1.5
  column_gap <- 4
  column_width <- (figure_width - 2 * margin - 2 * column_gap) / 3
  column_centre <- margin + column_width / 2 + (0:2) * (column_width + column_gap)
  boxes$x <- c(
    figure_width / 2, column_centre[1],
    mean(column_centre[2:3]), column_centre
  )
  boxes$width <- c(120, column_width, 2 * column_width + column_gap, rep(column_width, 3))

  # Rows from the top down. Every box of a row is as tall as the tallest, so
  # that the boxes of a row line up.
  row_gap <- 10
  bottom_space <- 13
  row_height <- tapply(boxes$content_height, boxes$row, max)
  figure_height <- 2 + sum(row_height) + 2 * row_gap + bottom_space
  row_top <- figure_height - 2 - c(0, row_height[1] + row_gap, row_height[1] + row_height[2] + 2 * row_gap)
  boxes$top <- row_top[boxes$row]
  boxes$bottom <- boxes$top - row_height[boxes$row]

  boxes$title_y <- boxes$top - padding
  boxes$functions_y <- boxes$title_y - line_height(title_size) - gap_inside
  boxes$note_y <- boxes$functions_y -
    count_lines(boxes$functions) * line_height(functions_size) - gap_inside

  # One arrow per row, from the bottom of one box to the top of the next. The
  # arrow from the overlap to the check stands for the coding, which the check
  # holds against the wording.
  arrows <- data.frame(
    from = c("bank", "bank", "overlap", "overlap", "embed", "embed"),
    to = c("overlap", "embed", "figures", "check", "check", "labels"),
    x = c(55, boxes$x[3], column_centre[1], column_centre[1] + 15, column_centre[2] + 10, column_centre[3] - 10),
    xend = c(column_centre[1], boxes$x[3], column_centre[1], column_centre[2] - 15, column_centre[2] + 5, column_centre[3])
  )
  arrows$y <- boxes$bottom[match(arrows$from, boxes$id)]
  arrows$yend <- boxes$top[match(arrows$to, boxes$id)]

  # The optional part of the package sits in a dashed frame, so that a reader
  # sees at once what needs Python and what does not.
  optional_frame <- data.frame(
    xmin = column_centre[2] - column_width / 2 - 2,
    xmax = figure_width - 0.5,
    ymin = min(boxes$bottom) - 2.5,
    ymax = boxes$top[boxes$id == "embed"] + 2.5
  )

  figure <- ggplot2::ggplot() +
    ggplot2::geom_rect(
      data = optional_frame,
      ggplot2::aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax),
      fill = NA, colour = baseline_colour, linewidth = 0.4, linetype = "dashed"
    ) +
    ggplot2::annotate(
      "text",
      x = figure_width - 1, y = optional_frame$ymin - 1.5,
      hjust = 1, vjust = 1, size = note_size, colour = ink_secondary,
      lineheight = line_spacing,
      label = "Optional: needs the wording of the items.\nreticulate installs Python and the model on first use."
    ) +
    ggplot2::geom_rect(
      data = boxes,
      ggplot2::aes(
        xmin = x - width / 2, xmax = x + width / 2,
        ymin = bottom, ymax = top
      ),
      fill = "#f6f6f6", colour = ink_secondary, linewidth = 0.35
    ) +
    ggplot2::geom_text(
      data = boxes,
      ggplot2::aes(x = x, y = title_y, label = title),
      fontface = "bold", size = title_size, colour = ink_primary, vjust = 1
    ) +
    ggplot2::geom_text(
      data = boxes,
      ggplot2::aes(x = x, y = functions_y, label = functions),
      family = "mono", size = functions_size, colour = ink_primary,
      vjust = 1, lineheight = line_spacing
    ) +
    ggplot2::geom_text(
      data = boxes,
      ggplot2::aes(x = x, y = note_y, label = note),
      size = note_size, colour = ink_secondary, vjust = 1, lineheight = line_spacing
    ) +
    ggplot2::geom_segment(
      data = arrows,
      ggplot2::aes(x = x, y = y, xend = xend, yend = yend),
      colour = ink_secondary, linewidth = 0.4,
      arrow = ggplot2::arrow(length = ggplot2::unit(2, "mm"), type = "closed")
    ) +
    ggplot2::coord_cartesian(
      xlim = c(0, figure_width), ylim = c(0, figure_height),
      expand = FALSE, clip = "off"
    ) +
    ggplot2::theme_void()

  list(figure = figure, width = figure_width / 25.4, height = figure_height / 25.4)
}

workflow_diagram <- draw_workflow_diagram()
save_figure(
  workflow_diagram$figure, "workflow.png",
  width = workflow_diagram$width, height = workflow_diagram$height
)
