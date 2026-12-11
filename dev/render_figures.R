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
