# The Shiny app: the same functions as the package, without writing code.
#
# The app holds no logic of its own. It reads an item bank, lets the user pick
# scales and options, and calls the exported plot and summary functions.

#' Open the scale overlap app
#'
#' Starts a Shiny app in which you can load one of the example item banks or
#' upload your own coding as a CSV file, choose the scales to compare, look at
#' the four figures and the summary tables, and download them.
#'
#' @param ... Arguments passed on to [shiny::shinyApp()], for example
#'   `options = list(launch.browser = TRUE)`.
#'
#' @return A Shiny app object. Printing it starts the app.
#'
#' @examples
#' if (interactive()) {
#'   run_overlap_app()
#' }
#' @export
run_overlap_app <- function(...) {
  shiny::shinyApp(ui = app_ui(), server = app_server, ...)
}


# ---- helpers ------------------------------------------------------------------

#' Guess which column of an uploaded file holds a variable
#'
#' Saves the user a click when the file uses common header names.
#'
#' @param column_names The headers of the uploaded file.
#' @param candidates Names to look for, in order of preference.
#' @return The first matching header, or `""` when none matches.
#' @noRd
guess_column <- function(column_names, candidates) {
  matches <- column_names[tolower(column_names) %in% candidates]
  if (length(matches) == 0) {
    return("")
  }
  matches[1]
}


#' Read the raw data frame the user selected
#'
#' @param data_source `"depression"`, `"depression_update"`, `"wellbeing"`,
#'   `"masculinity"` or `"upload"`.
#' @param upload_path Path of the uploaded file, or `NULL`.
#' @return A data frame, not yet in item bank format.
#' @noRd
read_raw_data <- function(data_source, upload_path = NULL) {
  if (data_source == "upload") {
    path <- upload_path
  } else {
    path <- system.file(
      "extdata", paste0(data_source, "_items.csv"),
      package = "scaleoverlap"
    )
  }
  utils::read.csv(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    na.strings = c("", "NA"),
    fileEncoding = "UTF-8-BOM"
  )
}


#' Turn an empty selection into NULL
#'
#' The column pickers use `""` for "this file has no such column", while
#' [as_item_bank()] expects `NULL`.
#'
#' @param value The value of a select input.
#' @return `NULL` or the value.
#' @noRd
empty_to_null <- function(value) {
  if (is.null(value) || value == "") {
    return(NULL)
  }
  value
}


#' Explain the colours when they are not one colour per group
#'
#' The figures switch colour off past twenty groups, and in highlight mode the
#' colours depend on a second set of ticks. Without a sentence in the app
#' the user sees a figure in one colour and no reason for it.
#'
#' @param colour_mode `"scale"`, `"construct"` or `"highlight"`.
#' @param group_count Number of scales (or constructs) that would need a colour.
#' @param highlighted_count Number of scales ticked for highlighting.
#' @param hue_count Number of colours in the palette. The default is the palette
#'   of the figures, so the app and the figures cannot disagree.
#' @return One sentence or two, or `""` when there is nothing to explain.
#' @noRd
describe_colouring <- function(colour_mode, group_count, highlighted_count,
                               hue_count = length(series_colours)) {
  if (colour_mode == "highlight") {
    if (highlighted_count == 0) {
      return("Tick the scales to highlight. All other scales are drawn in grey.")
    }
    if (highlighted_count > hue_count) {
      return(paste0(
        "At most ", hue_count, " scales can be highlighted, because more ",
        "colours cannot be told apart."
      ))
    }
    return("")
  }

  if (group_count <= hue_count) {
    return("")
  }
  if (colour_mode == "construct") {
    return(paste0(
      "More than ", hue_count, " constructs: all points are drawn in one ",
      "colour, because more colours cannot be told apart. Highlight up to ",
      hue_count, " scales instead."
    ))
  }
  paste0(
    "More than ", hue_count, " scales: all points are drawn in one colour, ",
    "because more colours cannot be told apart. Highlight up to ", hue_count,
    " scales, colour by construct or untick scales."
  )
}


# ---- user interface -------------------------------------------------------------

#' User interface of the app
#'
#' @return A Shiny UI definition.
#' @noRd
app_ui <- function() {
  sidebar <- bslib::sidebar(
    width = 320,
    shiny::radioButtons(
      inputId = "data_source",
      label = "Item bank",
      choices = c(
        "Example: depression scales" = "depression",
        "Example: depression scales of trials and for depression in men" = "depression_update",
        "Example: wellbeing scales" = "wellbeing",
        "Example: masculinity scales" = "masculinity",
        "Upload my own coding (CSV)" = "upload"
      )
    ),
    shiny::conditionalPanel(
      condition = "input.data_source == 'upload'",
      shiny::fileInput(inputId = "upload", label = NULL, accept = ".csv"),
      shiny::uiOutput(outputId = "column_pickers"),
      shiny::downloadLink(outputId = "download_template", label = "Download a CSV template")
    ),
    shiny::checkboxGroupInput(inputId = "scales", label = "Scales to compare", choices = NULL),
    shiny::selectInput(
      inputId = "colour_by",
      label = "Colour points by",
      choices = c(
        "Scale" = "scale",
        "Construct" = "construct",
        "Highlighted scales" = "highlight"
      )
    ),
    shiny::conditionalPanel(
      condition = "input.colour_by == 'highlight'",
      shiny::checkboxGroupInput(
        inputId = "highlighted_scales",
        label = "Scales to highlight",
        choices = NULL
      )
    ),
    shiny::helpText(shiny::textOutput(outputId = "colour_note", inline = TRUE)),
    shiny::selectInput(
      inputId = "domain_order",
      label = "Order domains by",
      choices = c(
        "Number of scales that cover them" = "frequency",
        "Order in the file" = "data",
        "Alphabet" = "alphabetical"
      )
    ),
    shiny::checkboxInput(
      inputId = "direct_only",
      label = "Overlap statistics count only direct coverage",
      value = FALSE
    ),
    shiny::selectInput(
      inputId = "download_format",
      label = "Figure download format",
      choices = c("PNG" = "png", "PDF" = "pdf")
    )
  )

  bslib::page_sidebar(
    title = "Content overlap between scales",
    sidebar = sidebar,
    # The figures have fixed heights and the page scrolls. With the default
    # (fillable = TRUE) bslib squeezes them into the window, and in a small
    # window the radial plot failed with "figure margins too large".
    fillable = FALSE,
    bslib::navset_card_tab(
      bslib::nav_panel(
        title = "Radial",
        shiny::plotOutput(outputId = "radial_plot", height = "760px"),
        shiny::downloadButton(outputId = "download_radial", label = "Download figure")
      ),
      bslib::nav_panel(
        title = "Matrix",
        shiny::uiOutput(outputId = "matrix_plot_container"),
        shiny::downloadButton(outputId = "download_matrix", label = "Download figure")
      ),
      bslib::nav_panel(
        title = "Pairwise overlap",
        shiny::plotOutput(outputId = "heatmap_plot", height = "620px"),
        shiny::downloadButton(outputId = "download_heatmap", label = "Download figure")
      ),
      bslib::nav_panel(
        title = "Overlap per scale",
        shiny::plotOutput(outputId = "scale_overlap_plot", height = "520px"),
        shiny::downloadButton(outputId = "download_scale_overlap", label = "Download figure")
      ),
      bslib::nav_panel(
        title = "Tables",
        shiny::h5("Whole item bank"),
        shiny::tableOutput(outputId = "overlap_table"),
        shiny::h5("Scales"),
        shiny::tableOutput(outputId = "scale_table"),
        shiny::downloadButton(outputId = "download_scale_table", label = "Download scales (CSV)"),
        shiny::h5("Content domains"),
        shiny::tableOutput(outputId = "domain_table"),
        shiny::downloadButton(outputId = "download_domain_table", label = "Download domains (CSV)")
      ),
      bslib::nav_panel(
        title = "Items",
        shiny::p(
          "The item bank as the app reads it: one row per link between an item",
          "and a content domain."
        ),
        shiny::tableOutput(outputId = "item_table")
      )
    )
  )
}


# ---- server ---------------------------------------------------------------------

#' Server logic of the app
#'
#' @param input,output,session The usual Shiny server arguments.
#' @return Nothing. Called by Shiny.
#' @noRd
app_server <- function(input, output, session) {

  # ---- data: raw file -> item bank -> selected scales ----

  raw_data <- shiny::reactive({
    if (input$data_source == "upload") {
      shiny::req(input$upload)
      read_raw_data("upload", upload_path = input$upload$datapath)
    } else {
      read_raw_data(input$data_source)
    }
  })

  # Column pickers appear only for uploads, pre-filled with a guess.
  output$column_pickers <- shiny::renderUI({
    column_names <- names(raw_data())
    optional_choices <- c("(none)" = "", column_names)
    shiny::tagList(
      shiny::selectInput(
        "column_item_id", "Item ID column", column_names,
        selected = guess_column(column_names, c("item_id", "item", "id"))
      ),
      shiny::selectInput(
        "column_scale", "Scale column", column_names,
        selected = guess_column(column_names, c("scale", "origin", "questionnaire", "instrument"))
      ),
      shiny::selectInput(
        "column_domain", "Domain column", column_names,
        selected = guess_column(column_names, c("domain", "symptom", "subscale"))
      ),
      shiny::selectInput(
        "column_direct", "Direct coverage column", optional_choices,
        selected = guess_column(column_names, c("direct", "direct_measure"))
      ),
      shiny::selectInput(
        "column_construct", "Construct column", optional_choices,
        selected = guess_column(column_names, c("construct"))
      ),
      shiny::selectInput(
        "column_item_text", "Item text column", optional_choices,
        selected = guess_column(column_names, c("item_text", "content", "text", "item_content"))
      )
    )
  })

  item_bank <- shiny::reactive({
    data <- raw_data()

    if (input$data_source == "upload") {
      # The pickers are rendered after the file arrives; wait for them.
      shiny::req(input$column_item_id, input$column_scale, input$column_domain)
      result <- tryCatch(
        as_item_bank(
          data,
          item_id = input$column_item_id,
          scale = input$column_scale,
          domain = input$column_domain,
          direct = empty_to_null(input$column_direct),
          construct = empty_to_null(input$column_construct),
          item_text = empty_to_null(input$column_item_text)
        ),
        error = function(condition) conditionMessage(condition)
      )
    } else {
      result <- as_item_bank(data)
    }

    # A wrong column choice should show its message in the app, not crash it.
    shiny::validate(shiny::need(is.data.frame(result), message = as.character(result)[1]))
    result
  })

  # Offer every scale of the bank, all ticked.
  shiny::observeEvent(item_bank(), {
    scales <- levels(item_bank()$scale)
    shiny::updateCheckboxGroupInput(session, "scales", choices = scales, selected = scales)
    # Which scales a figure is about is the user's decision: none is ticked.
    shiny::updateCheckboxGroupInput(
      session, "highlighted_scales",
      choices = scales, selected = character(0)
    )
  })

  selected_bank <- shiny::reactive({
    bank <- item_bank()
    # Before the checkboxes exist, input$scales is NULL: use all scales.
    selected_scales <- input$scales
    if (is.null(selected_scales)) {
      selected_scales <- levels(bank$scale)
    }
    # Ignore ticks left over from a previously loaded bank.
    selected_scales <- intersect(levels(bank$scale), selected_scales)
    shiny::validate(shiny::need(
      length(selected_scales) >= 2,
      message = "Select at least two scales to compare."
    ))
    bank <- bank[bank$scale %in% selected_scales, ]
    bank$scale <- droplevels(bank$scale)
    bank
  })

  # Colouring by construct needs constructs. Fall back to scales when the
  # bank has none, so the user never sees an error for a harmless choice.
  colour_by <- shiny::reactive({
    has_construct <- !all(is.na(selected_bank()$construct))
    if (input$colour_by == "construct" && has_construct) "construct" else "scale"
  })

  # The scales ticked for highlighting that are also part of the comparison.
  # Ticks left over from an unticked scale or a previous bank are ignored.
  highlighted_scales <- shiny::reactive({
    intersect(levels(selected_bank()$scale), input$highlighted_scales)
  })

  # In highlight mode the figures get their colours from highlight_scales().
  # In the other two modes NULL lets them use the palette.
  highlight_colours <- shiny::reactive({
    if (input$colour_by != "highlight") {
      return(NULL)
    }
    result <- tryCatch(
      highlight_scales(selected_bank(), scales = highlighted_scales()),
      error = function(condition) conditionMessage(condition)
    )
    # Too many ticks should show the message in the app, not crash it. A
    # colour vector has names, the error message has none.
    shiny::validate(shiny::need(!is.null(names(result)), message = result[1]))
    result
  })

  output$colour_note <- shiny::renderText({
    bank <- selected_bank()
    if (input$colour_by == "highlight") {
      colour_mode <- "highlight"
    } else {
      colour_mode <- colour_by()
    }
    if (colour_mode == "construct") {
      group_count <- length(unique(bank$construct))
    } else {
      group_count <- nlevels(bank$scale)
    }
    describe_colouring(
      colour_mode = colour_mode,
      group_count = group_count,
      highlighted_count = length(highlighted_scales())
    )
  })

  # ---- figures ----

  radial_plot <- shiny::reactive({
    plot_coverage_radial(
      selected_bank(),
      colour_by = colour_by(),
      domain_order = input$domain_order,
      colours = highlight_colours()
    )
  })
  matrix_plot <- shiny::reactive({
    plot_coverage_matrix(
      selected_bank(),
      colour_by = colour_by(),
      domain_order = input$domain_order,
      colours = highlight_colours()
    )
  })
  heatmap_plot <- shiny::reactive({
    plot_jaccard_heatmap(selected_bank(), direct_only = input$direct_only)
  })
  scale_overlap_plot <- shiny::reactive({
    plot_scale_overlap(selected_bank(), direct_only = input$direct_only)
  })

  matrix_height <- shiny::reactive({
    suggest_matrix_height(selected_bank())
  })

  output$radial_plot <- shiny::renderPlot(radial_plot(), res = 96)
  output$heatmap_plot <- shiny::renderPlot(heatmap_plot(), res = 96)
  output$scale_overlap_plot <- shiny::renderPlot(scale_overlap_plot(), res = 96)

  # The matrix grows with the number of domains, so its height is set from
  # the data instead of being fixed in the UI.
  output$matrix_plot_container <- shiny::renderUI({
    height_in_pixels <- round(matrix_height() * 96)
    shiny::plotOutput(outputId = "matrix_plot", height = paste0(height_in_pixels, "px"))
  })
  output$matrix_plot <- shiny::renderPlot(matrix_plot(), res = 96)

  # ---- tables ----

  output$overlap_table <- shiny::renderTable(
    summarise_overlap(selected_bank(), direct_only = input$direct_only)
  )
  output$scale_table <- shiny::renderTable(
    summarise_scales(selected_bank(), direct_only = input$direct_only)
  )
  output$domain_table <- shiny::renderTable(
    summarise_domains(selected_bank())
  )
  output$item_table <- shiny::renderTable(
    selected_bank()
  )

  # ---- downloads ----

  # One function builds all four figure downloads, so file naming and
  # resolution are decided in a single place.
  download_figure <- function(figure, file_stem, width, height) {
    shiny::downloadHandler(
      filename = function() {
        paste0(file_stem, ".", input$download_format)
      },
      content = function(file) {
        ggplot2::ggsave(
          filename = file,
          plot = figure(),
          device = input$download_format,
          width = width,
          height = height(),
          dpi = 300,
          bg = "white"
        )
      }
    )
  }

  output$download_radial <- download_figure(
    radial_plot, "coverage_radial",
    width = 9, height = function() 9.6
  )
  output$download_matrix <- download_figure(
    matrix_plot, "coverage_matrix",
    width = 8, height = matrix_height
  )
  output$download_heatmap <- download_figure(
    heatmap_plot, "jaccard_heatmap",
    width = 7.5, height = function() 7
  )
  output$download_scale_overlap <- download_figure(
    scale_overlap_plot, "scale_overlap",
    width = 8, height = function() 5.5
  )

  output$download_scale_table <- shiny::downloadHandler(
    filename = "scale_summary.csv",
    content = function(file) {
      scale_summary <- summarise_scales(selected_bank(), direct_only = input$direct_only)
      utils::write.csv(scale_summary, file, row.names = FALSE)
    }
  )
  output$download_domain_table <- shiny::downloadHandler(
    filename = "domain_summary.csv",
    content = function(file) {
      utils::write.csv(summarise_domains(selected_bank()), file, row.names = FALSE)
    }
  )
  output$download_template <- shiny::downloadHandler(
    filename = "item_bank_template.csv",
    content = function(file) {
      utils::write.csv(item_bank_template(), file, row.names = FALSE, na = "")
    }
  )
}
