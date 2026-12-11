# Figures are tested in two ways: the geometry helpers against values worked
# out by hand, and every plot function by building it completely
# (ggplot_build), which catches errors that only appear at drawing time.

test_that("clock_to_xy() puts 12 o'clock at the top and 3 o'clock on the right", {
  top <- clock_to_xy(radius = 1, angle = 0)
  right <- clock_to_xy(radius = 2, angle = pi / 2)

  expect_equal(c(top$x, top$y), c(0, 1))
  expect_equal(c(right$x, right$y), c(2, 0))
})

test_that("ring_radii() runs from the outer ring to the inner ring", {
  radii <- ring_radii(c("A", "B", "C"), inner_radius = 0.4)

  expect_equal(radii, c(A = 1, B = 0.7, C = 0.4))
  expect_equal(ring_radii("A"), c(A = 1))
})

test_that("spoke_angles() spreads the domains evenly outside the wedge", {
  half_angle <- pi / 6
  angles <- spoke_angles(c("d1", "d2", "d3", "d4"), half_angle = half_angle)

  # All spokes lie in the free part of the circle.
  expect_true(all(angles > half_angle))
  expect_true(all(angles < 2 * pi - half_angle))
  # Equal steps, and the layout is symmetric about the vertical axis.
  expect_equal(unname(diff(angles)), rep((2 * pi - 2 * half_angle) / 4, 3))
  expect_equal(unname(angles[1] + angles[4]), 2 * pi)
})

test_that("wedge_half_angle() widens for long names and stays within its bounds", {
  radii <- c(1, 0.42)
  short_names <- wedge_half_angle(c("A", "B"), radii, character_width = 0.022)
  long_names <- wedge_half_angle(c("A", "A much longer name"), radii, character_width = 0.022)
  huge_names <- wedge_half_angle(c("A", strrep("x", 200)), radii, character_width = 0.022)

  expect_equal(short_names, 14 * pi / 180)
  expect_gt(long_names, short_names)
  expect_equal(huge_names, 50 * pi / 180)
})

test_that("order_domains() offers three orders", {
  bank <- make_toy_bank()

  expect_equal(order_domains(bank, "data"), c("sad", "sleep", "fatigue", "appetite", "guilt"))
  expect_equal(order_domains(bank, "alphabetical"), c("appetite", "fatigue", "guilt", "sad", "sleep"))
  expect_equal(order_domains(bank, "frequency")[1:2], c("sad", "sleep"))
})

test_that("assign_group_colours() is stable, named and never recycles", {
  three <- assign_group_colours(c("A", "B", "C"))
  expect_named(three, c("A", "B", "C"))
  # Colours follow the position in the fixed palette, so "A" keeps its colour
  # when a later scale is removed.
  expect_equal(assign_group_colours(c("A", "B"))[["A"]], three[["A"]])

  # Nine groups get nine colours, and the first eight are those of eight groups.
  expect_no_message(nine <- assign_group_colours(as.character(1:9)))
  expect_equal(length(unique(nine)), 9)
  expect_equal(nine[1:8], assign_group_colours(as.character(1:8)))

  expect_message(many <- assign_group_colours(as.character(1:21)), "one colour")
  expect_equal(length(unique(many)), 1)

  own <- assign_group_colours(c("A", "B"), colours = c(B = "black", A = "red"))
  expect_equal(own, c(A = "red", B = "black"))
  expect_error(assign_group_colours(c("A", "B"), colours = c(A = "red")), "Missing: B")
})

test_that("every plot function builds on the toy bank", {
  bank <- make_toy_bank()
  figures <- list(
    plot_coverage_radial(bank),
    plot_coverage_matrix(bank),
    plot_jaccard_heatmap(bank),
    plot_scale_overlap(bank)
  )

  for (figure in figures) {
    # inherits() instead of expect_s3_class(): ggplot2 4.0 plots are S7 objects.
    expect_true(inherits(figure, "ggplot"))
    expect_no_error(ggplot2::ggplot_build(figure))
  }
})

test_that("every plot function builds on the example banks, without warnings", {
  for (name in c("depression", "depression_update", "wellbeing", "masculinity")) {
    bank <- example_item_bank(name)

    expect_no_warning(ggplot2::ggplot_build(plot_coverage_radial(bank)))
    expect_no_warning(ggplot2::ggplot_build(plot_coverage_matrix(bank)))
    expect_no_warning(ggplot2::ggplot_build(plot_jaccard_heatmap(bank)))
    expect_no_warning(ggplot2::ggplot_build(plot_scale_overlap(bank)))
  }
})

test_that("the radial plot draws one point per covered scale-domain pair", {
  bank <- example_item_bank("depression")
  figure <- plot_coverage_radial(bank)
  built <- ggplot2::ggplot_build(figure)

  # Layer 3 is the point layer (after spokes and rings).
  points <- built$data[[3]]
  expect_equal(nrow(points), nrow(coverage_table(bank)))

  # Every point lies on a ring between the inner radius and 1.
  distance_from_centre <- sqrt(points$x^2 + points$y^2)
  expect_true(all(distance_from_centre >= 0.42 - 1e-8))
  expect_true(all(distance_from_centre <= 1 + 1e-8))
})

test_that("colouring by construct works with constructs and fails clearly without", {
  wellbeing <- example_item_bank("wellbeing")

  expect_no_error(ggplot2::ggplot_build(plot_coverage_radial(wellbeing, colour_by = "construct")))
  expect_no_error(ggplot2::ggplot_build(plot_coverage_matrix(wellbeing, colour_by = "construct")))
  expect_error(plot_coverage_radial(make_toy_bank(), colour_by = "construct"), "construct column")
})

test_that("the palette has twenty different colours and starts with the first eight", {
  expect_equal(length(series_colours), 20)
  expect_equal(length(unique(series_colours)), 20)
  # Figures with up to eight scales must look as they did with eight colours.
  expect_equal(
    series_colours[1:8],
    c("#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647")
  )
})

test_that("up to twenty scales get a colour each, without a message", {
  eighteen_scales <- example_item_bank("depression_update")
  expect_no_message(figure <- plot_coverage_radial(eighteen_scales))
  expect_no_error(ggplot2::ggplot_build(figure))

  twenty_colours <- assign_group_colours(sprintf("Scale %02d", 1:20))
  expect_equal(unname(twenty_colours), series_colours)
})

test_that("a bank with more than twenty scales still draws, in one colour", {
  bank <- make_wide_bank(21)

  expect_message(figure <- plot_coverage_radial(bank), "one colour")
  expect_no_error(ggplot2::ggplot_build(figure))
  expect_message(colours <- assign_group_colours(levels(bank$scale)), "More than 20")
  expect_true(all(colours == single_series_colour))
})

test_that("highlight_scales() gives hues to the chosen scales and grey to the rest", {
  bank <- example_item_bank("depression_update")
  colours <- highlight_scales(bank, scales = c("GMDS", "PROMIS"))

  expect_equal(names(colours), levels(bank$scale))
  # Hues follow the order of the bank, not the order of the request.
  expect_equal(unname(colours[c("PROMIS", "GMDS")]), series_colours[1:2])
  expect_true(all(colours[setdiff(names(colours), c("PROMIS", "GMDS"))] == background_series_colour))

  # The vector is what the two coverage figures expect, and no message about
  # too many groups appears.
  expect_no_message(figure <- plot_coverage_radial(bank, colours = colours))
  expect_no_error(ggplot2::ggplot_build(figure))
  expect_no_error(ggplot2::ggplot_build(plot_coverage_matrix(bank, colours = colours)))

  # The awkward cases: nothing highlighted, an unknown scale, too many scales.
  expect_true(all(highlight_scales(bank, scales = character(0)) == background_series_colour))
  expect_error(highlight_scales(bank, scales = "No such scale"), "not in the item bank")
  wide_bank <- make_wide_bank(21)
  expect_error(
    highlight_scales(wide_bank, scales = levels(wide_bank$scale)),
    "At most 20 scales"
  )
})

test_that("a single scale can be drawn as a coverage plot", {
  bank <- make_toy_bank()
  one_scale <- bank[bank$scale == "A", ]

  expect_no_error(ggplot2::ggplot_build(plot_coverage_radial(one_scale)))
  expect_no_error(ggplot2::ggplot_build(plot_coverage_matrix(one_scale)))
  expect_error(plot_jaccard_heatmap(one_scale), "at least 2 scales")
})

test_that("titles can be replaced and switched off", {
  figure <- plot_coverage_matrix(make_toy_bank(), title = "My title", subtitle = "")

  expect_equal(figure$labels$title, "My title")
  expect_equal(figure$labels$subtitle, "")
})

test_that("suggest_matrix_height() grows with the number of domains", {
  bank <- make_toy_bank()

  # 5 domains * 0.2 + 2.2
  expect_equal(suggest_matrix_height(bank), 3.2)
  expect_gt(
    suggest_matrix_height(example_item_bank("depression")),
    suggest_matrix_height(bank)
  )
})
