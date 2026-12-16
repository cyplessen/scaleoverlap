# Purpose: draw the logo of the package (the hex sticker).
# Inputs:  the package source (loaded with pkgload, for the series colours).
#          The dot pattern of the logo is written out by hand below.
# Outputs: man/figures/logo.png, which the README, the website and R-universe
#          show.
# Run:     Rscript dev/make_logo.R   (from the package root)
#
# The logo is the radial coverage figure in small: each ring is a scale, each
# spoke a content domain, a filled dot an own item and a hollow dot part of a
# broader item.
#
# This script is not part of dev/render_figures.R and the check workflow does
# not run it: the name is set in the font Inter, which the GitHub runner does
# not have, so a run there would change the logo. Without Inter the name is
# drawn in the default sans font.
#
# After changing the logo, make the icons of the website again (they are
# copies of the logo in other sizes, in pkgdown/favicon/):
# pkgdown::build_favicons(overwrite = TRUE)

pkgload::load_all(".", quiet = TRUE)
library(ggplot2)

# ---- colours and sizes -------------------------------------------------------

# The rings get the first five series colours in their fixed order, so the
# logo looks like the figures of the package.
ring_colours <- series_colours[1:5]

# Fork: white paper and dark ink, as in the figures. A navy sticker with a
# white name was the alternative. It stands out more as a browser tab icon and
# on dark pages, but looks less like the figures. Yves chose the light one on
# 2026-12-16.
sticker_fill <- "#ffffff"
sticker_border <- "#16335c"
name_colour <- ink_primary
# A little darker than the gridlines of the figures (gridline_colour), which
# are too faint at the size of a logo.
hairline_colour <- "#dedede"

# The standard sticker is a hexagon of sqrt(3) x 2 inches with its points up
# and down. The hexagon below has a radius of 1, so at 280 pixels per inch one
# unit of the coordinates is one inch and the image is 485 x 560 pixels. That
# is twice the size the README shows, which keeps the logo sharp on
# high-resolution screens.
logo_width_pixels <- 485
logo_height_pixels <- 560
pixels_per_inch <- 280


# ---- the dot pattern ---------------------------------------------------------

# Each string is one content domain (a spoke), each character one scale (a
# ring, from the outermost to the innermost): "F" is an own item (filled dot),
# "H" is part of a broader item (hollow dot), "." means the scale does not
# cover the domain. As in plot_coverage_radial(), the domains run clockwise
# from the most to the least widely covered: a few are in every scale, many in
# only one.
#
# Fork: the pattern could be the coverage of the depression example bank. With
# eight scales and 52 domains the dots would be too small to see in a logo, so
# the pattern is made up: five scales, 22 domains.
domain_patterns <- c(
  "HFFFF", "HHFFH", "FFHFF", "HFFHF",
  "FH.FH", ".FFHF", "HF.FF",
  "F.FH.", ".HF.F", "HF..F",
  "..FF.", "F...H", ".F.F.",
  "..F..", "F....", "...F.", ".F...", "....F", "..F..", "...H.", "F....",
  ".F..."
)

# Turn the strings into one row per dot.
read_dot_pattern <- function(domain_patterns) {
  dots <- list()
  for (domain_index in seq_along(domain_patterns)) {
    symbols <- strsplit(domain_patterns[domain_index], split = "")[[1]]
    dots[[domain_index]] <- data.frame(
      domain = domain_index,
      scale = seq_along(symbols),
      symbol = symbols
    )
  }
  dots <- do.call(rbind, dots)
  dots[dots$symbol != ".", ]
}


# ---- geometry ----------------------------------------------------------------

# The corners of a hexagon with its points up and down.
make_hexagon <- function(radius) {
  angles <- (90 + 60 * 0:5) * pi / 180
  data.frame(x = radius * cos(angles), y = radius * sin(angles))
}

# The figure sits a little above the middle, which leaves room for the name.
centre_y <- 0.185
ring_radii <- seq(from = 0.58, to = 0.3, length.out = 5)

# The gap at the top is where the figure writes the scale names.
gap_degrees <- 56
spoke_count <- length(domain_patterns)
spoke_step <- (360 - gap_degrees) / (spoke_count - 1)
spoke_degrees <- 90 - gap_degrees / 2 - spoke_step * (seq_len(spoke_count) - 1)
spoke_radians <- spoke_degrees * pi / 180

dots <- read_dot_pattern(domain_patterns)
dots$x <- ring_radii[dots$scale] * cos(spoke_radians[dots$domain])
dots$y <- centre_y + ring_radii[dots$scale] * sin(spoke_radians[dots$domain])
dots$colour <- ring_colours[dots$scale]
# A hollow dot is filled with the sticker colour, so the hairlines do not show
# through it.
dots$fill <- ifelse(dots$symbol == "F", dots$colour, sticker_fill)

# Hairlines: one arc per ring and one line per spoke.
arc_radians <- seq(
  from = min(spoke_radians), to = max(spoke_radians), length.out = 200
)
ring_arcs <- expand.grid(radians = arc_radians, radius = ring_radii)
ring_arcs$x <- ring_arcs$radius * cos(ring_arcs$radians)
ring_arcs$y <- centre_y + ring_arcs$radius * sin(ring_arcs$radians)

spoke_start <- min(ring_radii) - 0.035
spoke_end <- max(ring_radii) + 0.035
spoke_lines <- data.frame(
  x = spoke_start * cos(spoke_radians),
  y = centre_y + spoke_start * sin(spoke_radians),
  xend = spoke_end * cos(spoke_radians),
  yend = centre_y + spoke_end * sin(spoke_radians)
)

# Short bars in the gap stand for the scale names, one per ring. They differ
# in length as names do.
name_bar_widths <- c(0.15, 0.1, 0.13, 0.14, 0.09)
name_bars <- data.frame(
  x = -name_bar_widths / 2,
  xend = name_bar_widths / 2,
  y = centre_y + ring_radii,
  colour = ring_colours
)


# ---- draw --------------------------------------------------------------------

# The border is a large hexagon in the border colour with a smaller one in the
# fill colour on top. A stroked outline would stick out over the edge of the
# sticker by half its width.
logo <- ggplot() +
  geom_polygon(data = make_hexagon(1), aes(x, y), fill = sticker_border) +
  geom_polygon(data = make_hexagon(0.93), aes(x, y), fill = sticker_fill) +
  geom_path(
    data = ring_arcs, aes(x, y, group = radius),
    colour = hairline_colour, linewidth = 0.25
  ) +
  geom_segment(
    data = spoke_lines, aes(x = x, y = y, xend = xend, yend = yend),
    colour = hairline_colour, linewidth = 0.25
  ) +
  geom_segment(
    data = name_bars, aes(x = x, y = y, xend = xend, yend = y, colour = colour),
    linewidth = 0.75, lineend = "round"
  ) +
  # Filled and hollow dots are the same circle with an outline in the colour
  # of the ring, so both have exactly the same size.
  geom_point(
    data = dots, aes(x, y, colour = colour, fill = fill),
    shape = 21, size = 1.25, stroke = 0.5
  ) +
  annotate(
    "text",
    x = 0, y = -0.572, label = "scaleoverlap",
    family = "Inter", fontface = "bold", size = 3.8, colour = name_colour
  ) +
  scale_colour_identity() +
  scale_fill_identity() +
  # The limits are the box around the hexagon, so the sticker fills the image
  # and everything outside it stays transparent.
  coord_fixed(
    xlim = c(-sqrt(3) / 2, sqrt(3) / 2), ylim = c(-1, 1), expand = FALSE
  ) +
  theme_void() +
  theme(plot.margin = margin(0, 0, 0, 0))

output_file <- file.path("man", "figures", "logo.png")
ggsave(
  filename = output_file,
  plot = logo,
  width = logo_width_pixels,
  height = logo_height_pixels,
  units = "px",
  dpi = pixels_per_inch,
  bg = "transparent"
)
message("Saved ", output_file)
