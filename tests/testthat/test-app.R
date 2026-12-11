test_that("guess_column() finds common header names and gives up politely", {
  headers <- c("Item_ID", "origin", "content", "domain")

  expect_equal(guess_column(headers, c("item_id", "id")), "Item_ID")
  expect_equal(guess_column(headers, c("scale", "origin")), "origin")
  expect_equal(guess_column(headers, c("construct")), "")
})

test_that("empty_to_null() maps an empty selection to NULL", {
  expect_null(empty_to_null(""))
  expect_null(empty_to_null(NULL))
  expect_equal(empty_to_null("construct"), "construct")
})

test_that("read_raw_data() reads the example files", {
  raw <- read_raw_data("wellbeing")

  expect_true(all(c("item_id", "scale", "construct", "domain") %in% names(raw)))
})

test_that("the user interface can be built", {
  expect_true(inherits(app_ui(), c("shiny.tag.list", "shiny.tag")))
  expect_s3_class(run_overlap_app(), "shiny.appobj")
})

test_that("the server produces figures and tables for an example bank", {
  shiny::testServer(app_server, {
    session$setInputs(
      data_source = "depression",
      colour_by = "scale",
      domain_order = "frequency",
      direct_only = FALSE,
      download_format = "png"
    )

    expect_equal(nlevels(selected_bank()$scale), 8)
    expect_true(inherits(radial_plot(), "ggplot"))
    expect_true(inherits(matrix_plot(), "ggplot"))
    expect_true(inherits(heatmap_plot(), "ggplot"))
    expect_true(inherits(scale_overlap_plot(), "ggplot"))

    # Unticking scales narrows the comparison.
    session$setInputs(scales = c("PHQ-9", "BDI", "HRSD"))
    expect_equal(levels(selected_bank()$scale), c("PHQ-9", "BDI", "HRSD"))

    # Fewer than two scales is a validation message, not a crash.
    session$setInputs(scales = "PHQ-9")
    expect_error(selected_bank(), "at least two scales")
  })
})

test_that("colouring by construct falls back to scales when there are no constructs", {
  shiny::testServer(app_server, {
    session$setInputs(
      data_source = "depression", colour_by = "construct",
      domain_order = "frequency", direct_only = FALSE
    )
    expect_equal(colour_by(), "scale")

    session$setInputs(data_source = "wellbeing")
    expect_equal(colour_by(), "construct")
  })
})

test_that("the depression update example loads in the app and can be coloured by construct", {
  shiny::testServer(app_server, {
    session$setInputs(
      data_source = "depression_update", colour_by = "construct",
      domain_order = "frequency", direct_only = FALSE
    )
    expect_equal(nlevels(selected_bank()$scale), 18)
    expect_equal(colour_by(), "construct")
    expect_true(inherits(radial_plot(), "ggplot"))
  })
})

test_that("describe_colouring() explains every case in which colour is not one colour per group", {
  expect_equal(describe_colouring("scale", group_count = 8, highlighted_count = 0), "")
  expect_equal(describe_colouring("scale", group_count = 20, highlighted_count = 0), "")
  expect_match(describe_colouring("scale", group_count = 21, highlighted_count = 0), "one colour")
  expect_match(describe_colouring("construct", group_count = 21, highlighted_count = 0), "constructs")
  expect_match(describe_colouring("highlight", group_count = 11, highlighted_count = 0), "Tick the scales")
  expect_equal(describe_colouring("highlight", group_count = 11, highlighted_count = 3), "")
  expect_match(describe_colouring("highlight", group_count = 25, highlighted_count = 21), "At most 20")
})

test_that("the app highlights the ticked scales", {
  shiny::testServer(app_server, {
    session$setInputs(
      data_source = "depression_update", colour_by = "scale",
      domain_order = "frequency", direct_only = FALSE
    )
    # Eighteen scales coloured by scale: a colour each, so nothing to explain.
    expect_null(highlight_colours())
    expect_equal(output$colour_note, "")

    session$setInputs(colour_by = "highlight")
    expect_match(output$colour_note, "Tick the scales")
    expect_true(inherits(radial_plot(), "ggplot"))

    session$setInputs(highlighted_scales = c("PROMIS", "MDRS-22", "GMDS"))
    colours <- highlight_colours()
    expect_equal(unname(colours[c("PROMIS", "MDRS-22", "GMDS")]), series_colours[1:3])
    expect_equal(sum(colours == background_series_colour), 15)
    expect_equal(output$colour_note, "")
    expect_true(inherits(radial_plot(), "ggplot"))
    expect_true(inherits(matrix_plot(), "ggplot"))

    # A highlighted scale that is unticked from the comparison is ignored.
    session$setInputs(scales = setdiff(levels(item_bank()$scale), "GMDS"))
    expect_equal(highlighted_scales(), c("PROMIS", "MDRS-22"))
  })
})

test_that("the app explains a figure in one colour and too many highlighted scales", {
  # No example bank has more than twenty scales, so one is uploaded.
  upload_path <- tempfile(fileext = ".csv")
  on.exit(unlink(upload_path))
  wide_bank <- make_wide_bank(21)
  utils::write.csv(as.data.frame(wide_bank), upload_path, row.names = FALSE)

  shiny::testServer(app_server, {
    session$setInputs(
      data_source = "upload",
      upload = data.frame(name = "wide_bank.csv", datapath = upload_path),
      column_item_id = "item_id",
      column_scale = "scale",
      column_domain = "domain",
      column_direct = "direct",
      column_construct = "",
      column_item_text = "",
      colour_by = "scale",
      domain_order = "frequency",
      direct_only = FALSE
    )
    session$setInputs(scales = levels(item_bank()$scale))

    # 21 scales coloured by scale: one colour, and the app says why.
    expect_match(output$colour_note, "More than 20 scales")
    expect_true(inherits(radial_plot(), "ggplot"))

    # More highlighted scales than colours is a message, not a crash.
    session$setInputs(
      colour_by = "highlight",
      highlighted_scales = levels(item_bank()$scale)
    )
    expect_error(highlight_colours(), "At most 20 scales")
    expect_match(output$colour_note, "At most 20")
  })
})

test_that("the masculinity example loads in the app", {
  shiny::testServer(app_server, {
    session$setInputs(
      data_source = "masculinity", colour_by = "construct",
      domain_order = "frequency", direct_only = FALSE
    )
    expect_equal(nlevels(selected_bank()$scale), 9)
    expect_equal(colour_by(), "construct")
    # Nine constructs get a colour each, so there is nothing to explain.
    expect_equal(output$colour_note, "")
    expect_true(inherits(radial_plot(), "ggplot"))
    expect_true(inherits(matrix_plot(), "ggplot"))
  })
})

test_that("an uploaded file is read with the columns the user picked", {
  upload_path <- system.file("extdata", "wellbeing_items.csv", package = "scaleoverlap")

  shiny::testServer(app_server, {
    session$setInputs(
      data_source = "upload",
      # Shiny hands the server a data frame that describes the uploaded file.
      upload = data.frame(name = "wellbeing_items.csv", datapath = upload_path),
      column_item_id = "item_id",
      column_scale = "scale",
      column_domain = "domain",
      column_direct = "direct",
      column_construct = "construct",
      column_item_text = "item_text",
      colour_by = "construct",
      domain_order = "frequency",
      direct_only = FALSE
    )

    expect_equal(nlevels(item_bank()$scale), 8)
    expect_equal(colour_by(), "construct")
    expect_true(inherits(radial_plot(), "ggplot"))

    # A wrong column choice is a message in the app, not a crash.
    session$setInputs(column_direct = "item_text")
    expect_error(item_bank(), "Cannot read these values")
  })
})
