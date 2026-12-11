# The item bank is the one data structure of this package.
#
# It is a plain tibble, not a special class. That is on purpose: the user can
# filter, join and edit it with ordinary dplyr code, and every function in the
# package simply checks the columns it needs before it starts.
#
# One row = one link between an item and a content domain.
# An item that touches three domains therefore has three rows.

#' Bring an item bank into the standard format
#'
#' Takes any data frame that lists items, the scale each item belongs to and
#' the content domain each item measures, and returns it in the format every
#' other function of the package expects.
#'
#' An item may measure more than one domain. There are two ways to say so:
#' repeat the item on several rows, or write several domains into one cell,
#' separated by `domain_sep` (for example `"Early insomnia; Hypersomnia"`).
#' Both can be mixed in the same file.
#'
#' The `direct` column separates two kinds of coverage, following Fried (2017):
#' a scale covers a domain *directly* when it has an item that is specifically
#' about that domain, and *indirectly* when the domain is only one part of a
#' broader item. If no `direct` column is given, or a cell is empty, the rule
#' is: an item with exactly one domain covers it directly, an item with several
#' domains covers each of them indirectly.
#'
#' @param data A data frame with one row per item, or one row per item-domain
#'   link.
#' @param item_id Name of the column that identifies the item. Must be unique
#'   within a scale.
#' @param scale Name of the column with the scale (questionnaire) the item
#'   belongs to.
#' @param domain Name of the column with the content domain(s) of the item.
#' @param direct Name of the column that says whether the item measures the
#'   domain directly. Accepts `TRUE`/`FALSE`, `1`/`0`, `"yes"`/`"no"` and
#'   `"direct"`/`"indirect"`. Optional. If `NULL`, a column called `direct` is
#'   used when it exists.
#' @param item_text Name of the column with the item wording. Optional. If
#'   `NULL`, a column called `item_text` is used when it exists.
#' @param construct Name of the column with the construct a scale is meant to
#'   measure (for example "Meaning" or "Happiness"). Optional, and only needed
#'   when the scales in the bank target different constructs. If `NULL`, a
#'   column called `construct` is used when it exists.
#' @param domain_sep Separator between several domains in one cell.
#'
#' @return A tibble with the columns `item_id`, `scale` (a factor whose levels
#'   keep the order in which the scales first appear), `construct`, `domain`,
#'   `direct` and `item_text`, one row per item-domain link.
#'
#' @examples
#' raw <- data.frame(
#'   id = c("a1", "a2", "b1"),
#'   questionnaire = c("Scale A", "Scale A", "Scale B"),
#'   symptom = c("Sad mood", "Early insomnia; Hypersomnia", "Sad mood")
#' )
#' as_item_bank(raw, item_id = "id", scale = "questionnaire", domain = "symptom")
#' @export
as_item_bank <- function(data,
                         item_id = "item_id",
                         scale = "scale",
                         domain = "domain",
                         direct = NULL,
                         item_text = NULL,
                         construct = NULL,
                         domain_sep = ";") {
  if (!is.data.frame(data)) {
    stop("`data` must be a data frame.", call. = FALSE)
  }

  # The three required columns must exist. Naming the missing ones saves the
  # user a round of guessing when a CSV has slightly different headers.
  required_columns <- c(item_id = item_id, scale = scale, domain = domain)
  missing_columns <- required_columns[!required_columns %in% names(data)]
  if (length(missing_columns) > 0) {
    stop(
      "Column(s) not found in `data`: ",
      paste0("`", missing_columns, "`", collapse = ", "),
      ". Available columns: ",
      paste0("`", names(data), "`", collapse = ", "), ".",
      call. = FALSE
    )
  }

  # Optional columns fall back to their standard name, so a file that already
  # uses the standard names needs no arguments at all.
  direct <- find_optional_column(data, direct, standard_name = "direct")
  item_text <- find_optional_column(data, item_text, standard_name = "item_text")
  construct <- find_optional_column(data, construct, standard_name = "construct")

  # Pull the columns out one by one. Text is trimmed because "Sad mood" and
  # "Sad mood " would otherwise count as two domains. Optional columns that
  # are not in the data become missing values.
  n_rows <- nrow(data)
  item_id_values <- clean_text(data[[item_id]])
  scale_values <- clean_text(data[[scale]])
  domain_values <- clean_text(data[[domain]])

  construct_values <- rep(NA_character_, n_rows)
  if (!is.null(construct)) {
    construct_values <- clean_text(data[[construct]])
  }
  direct_values <- rep(NA, n_rows)
  if (!is.null(direct)) {
    direct_values <- parse_direct(data[[direct]])
  }
  item_text_values <- rep(NA_character_, n_rows)
  if (!is.null(item_text)) {
    item_text_values <- clean_text(data[[item_text]])
  }

  bank <- dplyr::tibble(
    item_id = item_id_values,
    scale = scale_values,
    construct = construct_values,
    domain = domain_values,
    direct = direct_values,
    item_text = item_text_values
  )

  if (anyNA(bank$item_id) || anyNA(bank$scale)) {
    stop("`item_id` and `scale` must not contain missing or empty values.", call. = FALSE)
  }

  # Items without a domain cannot contribute to any overlap. They are common
  # while a coding is still in progress, so warn and carry on instead of failing.
  is_uncoded <- is.na(bank$domain)
  if (any(is_uncoded)) {
    warning(
      sum(is_uncoded), " row(s) have no domain and were dropped.",
      call. = FALSE
    )
    bank <- bank[!is_uncoded, ]
  }
  if (nrow(bank) == 0) {
    stop("No rows with a domain are left in `data`.", call. = FALSE)
  }

  bank <- split_domains(bank, domain_sep = domain_sep)
  bank <- fill_direct(bank)
  bank <- merge_duplicate_links(bank)
  check_construct_per_scale(bank)

  # A factor keeps the scales in the order of the data. Every table and figure
  # then uses that order without the user having to pass it around.
  bank$scale <- factor(bank$scale, levels = unique(bank$scale))

  bank
}


#' Read an item bank from a CSV file
#'
#' A thin wrapper: reads the file and passes it to [as_item_bank()].
#'
#' @param path Path to a CSV file.
#' @param ... Column names and other arguments passed on to [as_item_bank()].
#'
#' @return An item bank, see [as_item_bank()].
#'
#' @examples
#' path <- system.file("extdata", "depression_items.csv", package = "scaleoverlap")
#' read_item_bank(path)
#' @export
read_item_bank <- function(path, ...) {
  if (!file.exists(path)) {
    stop("File not found: ", path, call. = FALSE)
  }
  # check.names = FALSE keeps headers such as "item text" as they are, so the
  # names the user sees in the file are the names they pass to as_item_bank().
  data <- utils::read.csv(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    na.strings = c("", "NA"),
    fileEncoding = "UTF-8-BOM"
  )
  as_item_bank(data, ...)
}


#' Load one of the example item banks
#'
#' Five coded item banks ship with the package as CSV files, so that they
#' double as examples of the input format.
#'
#' * `"depression"`: eight depression scales (PHQ-9, BDI-II, HRSD, CES-D, IDS,
#'   QIDS, MADRS, SDS) coded to symptoms. For the seven scales analysed by
#'   Fried (2017), the symptoms each scale covers are those of the coding
#'   published with that paper.
#' * `"depression_update"`: the same eight scales plus the PROMIS Depression
#'   item bank (28 items), the Male Depression Risk Scale (MDRS-22), the
#'   Gotland Male Depression Scale (GMDS) and seven further self-report
#'   scales used as outcomes in trials of psychotherapy (Miguel et al., 2025):
#'   the Beck Depression Inventory of 1961 (BDI-I), the Geriatric Depression
#'   Scale (GDS), the Edinburgh Postnatal Depression Scale (EPDS) and the
#'   depression scales of the SCL-90, the HADS, the IDAS and the BASIS-24.
#'   Eighteen scales in all. The `construct` column separates the two
#'   male-specific scales ("Male-typical depression") from the other sixteen
#'   ("Depression").
#' * `"depression_llm"`: a pool of 25 language-model-written depression items,
#'   coded the same way. Bind it to the depression bank to see how a new item
#'   pool compares with established scales.
#' * `"wellbeing"`: eight scales of life satisfaction, happiness, wellbeing,
#'   meaning, psychological richness and openness. This one has a `construct`
#'   column.
#' * `"masculinity"`: nine scales used in research on traditional masculinity
#'   ideology: the CMNI-30, the MRNI-SF, the GRCS-SF, the Gender Role
#'   Discrepancy Stress scale (GRDS), the four-item Precarious Manhood Beliefs
#'   scale (PMB), the Masculine Sexual Entitlement Norms scale (MSEN-25), the
#'   Man Box Scale, the Toxic Masculinity Scale (TMS-28) and the Gender
#'   Equitable Men Scale (GEM). The `construct` column holds what each scale
#'   names as its construct.
#'
#' With the exception named above, the codings are illustrative. They were
#' prepared for this package and are not a published content analysis. The
#' link between a single item and a symptom is always ours, also for the scales
#' of Fried (2017), whose coding is published per scale. The `item_text` column
#' never holds the original wording of an instrument: the depression,
#' masculinity and wellbeing banks have short content labels. Check codings and item
#' lists against the original instruments before using them in a paper.
#' What each bank holds and how it was coded: `vignette("example-banks")`.
#'
#' @param name Which bank to load.
#'
#' @return An item bank, see [as_item_bank()].
#'
#' @examples
#' depression <- example_item_bank("depression")
#' summarise_overlap(depression)
#' @export
example_item_bank <- function(name = c("depression", "depression_update",
                                       "depression_llm", "wellbeing",
                                       "masculinity")) {
  name <- match.arg(name)
  path <- system.file("extdata", paste0(name, "_items.csv"), package = "scaleoverlap")
  if (path == "") {
    stop("Example file for `", name, "` not found in the installed package.", call. = FALSE)
  }
  read_item_bank(path)
}


#' A small template that shows the input format
#'
#' Returns a few made-up rows that show every column [as_item_bank()]
#' understands. Write it to a CSV file, replace the rows with your own coding
#' and read it back with [read_item_bank()].
#'
#' @return A data frame with the columns `item_id`, `scale`, `construct`,
#'   `item_text`, `domain` and `direct`.
#'
#' @examples
#' template <- item_bank_template()
#' template
#' as_item_bank(template)
#' @export
item_bank_template <- function() {
  data.frame(
    item_id = c("a_1", "a_2", "a_3", "b_1", "b_2"),
    scale = c("Scale A", "Scale A", "Scale A", "Scale B", "Scale B"),
    construct = c("Depression", "Depression", "Depression", "Depression", "Depression"),
    item_text = c(
      "I feel sad",
      "Trouble falling asleep or sleeping too much",
      "I feel tired",
      "Low mood, hopelessness",
      "Waking up too early"
    ),
    # Two ways to code several domains: one cell with a separator (a_2), or
    # one row per domain. An empty `direct` cell is filled in by the rule
    # described in as_item_bank().
    domain = c(
      "Sad mood",
      "Early insomnia; Hypersomnia",
      "Fatigue",
      "Sad mood; Hopelessness",
      "Late insomnia"
    ),
    direct = c(NA, NA, NA, NA, TRUE),
    stringsAsFactors = FALSE
  )
}


# ---- internal helpers --------------------------------------------------------

#' Decide which column to use for an optional variable
#'
#' @param data The raw data frame.
#' @param column The column name the user passed, or `NULL`.
#' @param standard_name The name to fall back on when `column` is `NULL`.
#' @return A column name, or `NULL` when the variable is not in the data.
#' @noRd
find_optional_column <- function(data, column, standard_name) {
  if (is.null(column)) {
    if (standard_name %in% names(data)) {
      return(standard_name)
    }
    return(NULL)
  }
  # A name the user typed explicitly must exist. Failing silently here would
  # hide a typo and quietly change the results.
  if (!column %in% names(data)) {
    stop("Column `", column, "` not found in `data`.", call. = FALSE)
  }
  column
}


#' Trim text and turn empty strings into missing values
#'
#' @param x A vector.
#' @return A character vector.
#' @noRd
clean_text <- function(x) {
  x <- trimws(as.character(x))
  x[x == ""] <- NA_character_
  x
}


#' Read the many ways people write yes and no in a spreadsheet
#'
#' @param x A logical, numeric or character vector.
#' @return A logical vector. Empty cells become `NA`.
#' @noRd
parse_direct <- function(x) {
  if (is.logical(x)) {
    return(x)
  }
  if (is.numeric(x)) {
    if (any(!x %in% c(0, 1) & !is.na(x))) {
      stop("A numeric `direct` column may only contain 0 and 1.", call. = FALSE)
    }
    return(x == 1)
  }

  text <- tolower(clean_text(x))
  true_words <- c("true", "t", "yes", "y", "1", "direct", "specific")
  false_words <- c("false", "f", "no", "n", "0", "indirect", "compound")

  result <- rep(NA, length(text))
  result[text %in% true_words] <- TRUE
  result[text %in% false_words] <- FALSE

  # Anything that is neither empty nor a known word is a data-entry error.
  is_unknown <- !is.na(text) & is.na(result)
  if (any(is_unknown)) {
    stop(
      "Cannot read these values of the `direct` column: ",
      paste0("\"", unique(x[is_unknown]), "\"", collapse = ", "),
      ". Use TRUE/FALSE, 1/0, yes/no or direct/indirect.",
      call. = FALSE
    )
  }
  result
}


#' Turn cells with several domains into one row per domain
#'
#' @param bank A tibble with a `domain` column.
#' @param domain_sep The separator between domains in one cell.
#' @return The tibble with one row per item-domain link.
#' @noRd
split_domains <- function(bank, domain_sep) {
  # fixed = TRUE so that a separator such as "|" or "." is taken literally and
  # not read as a regular expression.
  domains_per_row <- strsplit(bank$domain, split = domain_sep, fixed = TRUE)
  domains_per_row <- lapply(domains_per_row, clean_text)
  domains_per_row <- lapply(domains_per_row, function(domains) domains[!is.na(domains)])

  n_domains <- lengths(domains_per_row)
  if (any(n_domains == 0)) {
    stop("A `domain` cell contains only separators.", call. = FALSE)
  }

  # Repeat every row once per domain it lists, then put one domain in each copy.
  row_index <- rep(seq_len(nrow(bank)), times = n_domains)
  bank <- bank[row_index, ]
  bank$domain <- unlist(domains_per_row)
  bank
}


#' Fill missing values of `direct` from the number of domains per item
#'
#' The rule (Fried, 2017): an item that maps to one domain measures it
#' directly; an item that maps to several domains is a compound item and
#' measures each of them only indirectly.
#'
#' @param bank A tibble with `scale`, `item_id` and `direct`.
#' @return The tibble with no missing values in `direct`.
#' @noRd
fill_direct <- function(bank) {
  bank <- dplyr::group_by(bank, .data$scale, .data$item_id)
  bank <- dplyr::mutate(bank, n_domains_of_item = dplyr::n_distinct(.data$domain))
  bank <- dplyr::ungroup(bank)

  is_missing <- is.na(bank$direct)
  bank$direct[is_missing] <- bank$n_domains_of_item[is_missing] == 1
  bank$direct <- as.logical(bank$direct)

  bank$n_domains_of_item <- NULL
  bank
}


#' Keep one row per item-domain link
#'
#' The same link can appear twice, for example after a domain was renamed
#' during harmonisation. Counting it twice would inflate item counts.
#'
#' @param bank A tibble with one row per item-domain link.
#' @return The tibble without duplicated links. A link counts as direct if any
#'   of its copies was direct.
#' @noRd
merge_duplicate_links <- function(bank) {
  bank <- dplyr::group_by(bank, .data$scale, .data$item_id, .data$domain)
  bank <- dplyr::mutate(bank, direct = any(.data$direct))
  bank <- dplyr::ungroup(bank)

  is_duplicate <- duplicated(bank[, c("scale", "item_id", "domain")])
  bank[!is_duplicate, ]
}


#' Stop if a scale is assigned to more than one construct
#'
#' @param bank A tibble with `scale` and `construct`.
#' @return `NULL`, invisibly. Called for its error.
#' @noRd
check_construct_per_scale <- function(bank) {
  constructs_per_scale <- tapply(
    bank$construct,
    bank$scale,
    function(constructs) length(unique(constructs))
  )
  bad_scales <- names(constructs_per_scale)[constructs_per_scale > 1]
  if (length(bad_scales) > 0) {
    stop(
      "Each scale must belong to exactly one construct. Check: ",
      paste(bad_scales, collapse = ", "), ".",
      call. = FALSE
    )
  }
  invisible(NULL)
}


#' Check an item bank and drop scales that are no longer in it
#'
#' Every exported function calls this first. It gives one clear error when the
#' input is not an item bank, and it makes filtered banks behave: after
#' `dplyr::filter(bank, scale != "BDI")` the factor still remembers "BDI", and
#' without `droplevels()` an empty ring or column would appear in the figures.
#'
#' @param bank An item bank.
#' @param min_scales The smallest number of scales the calling function can
#'   work with.
#' @return The checked item bank.
#' @noRd
prepare_bank <- function(bank, min_scales = 1) {
  if (!is.data.frame(bank)) {
    stop("`bank` must be an item bank. Create one with as_item_bank().", call. = FALSE)
  }
  needed_columns <- c("item_id", "scale", "construct", "domain", "direct", "item_text")
  missing_columns <- setdiff(needed_columns, names(bank))
  if (length(missing_columns) > 0) {
    stop(
      "`bank` is not in the item bank format (missing: ",
      paste(missing_columns, collapse = ", "),
      "). Create one with as_item_bank().",
      call. = FALSE
    )
  }
  if (nrow(bank) == 0) {
    stop("`bank` has no rows.", call. = FALSE)
  }

  # Accept a character `scale` too, in case the user rebuilt the column.
  if (!is.factor(bank$scale)) {
    bank$scale <- factor(bank$scale, levels = unique(bank$scale))
  }
  bank$scale <- droplevels(bank$scale)

  n_scales <- nlevels(bank$scale)
  if (n_scales < min_scales) {
    stop(
      "This needs at least ", min_scales, " scales, but `bank` has ", n_scales, ".",
      call. = FALSE
    )
  }
  bank
}
