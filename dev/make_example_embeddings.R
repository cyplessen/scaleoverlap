# Purpose: embed the items and labels of the example banks once, so that the
#          README and the gallery on the website can show the two figures of
#          the embedding check with the output of a real model.
# Inputs:  the package source (loaded with pkgload) and its example banks.
# Outputs: dev/example_embeddings/all-mpnet-base-v2.rds, a list with the
#          embeddings of the items (`items`), of the labels (`labels`), the
#          name of the model and the versions that made them.
# Run:     Rscript dev/make_example_embeddings.R   (from the package root)
#
# Needs Python: embed_items() calls the Python library sentence-transformers
# through reticulate. The check workflow has no Python, so it does not run
# this script; it reads the stored file instead (dev/render_figures.R). Run
# it again by hand only when the example banks change.
#
# The example banks hold short content labels, not the wording of the items,
# and those labels were written by the person who coded the items. So these
# embeddings show what the figures look like; they are no test of the coding
# of the example banks. The figures that use them say so.

pkgload::load_all(".", quiet = TRUE)

model <- "sentence-transformers/all-mpnet-base-v2"

depression <- example_item_bank("depression")
depression_llm <- example_item_bank("depression_llm")
wellbeing <- example_item_bank("wellbeing")

# The depression scales get a construct only here, so that the gallery can
# put them next to the wellbeing scales in one figure of labels against
# content. The example bank itself has no `construct` column, because all its
# scales measure depression.
depression$construct <- "Depression"

# One bank with every item, so that every item is embedded once. Item ids are
# unique across the three banks.
all_items <- dplyr::bind_rows(depression, depression_llm, wellbeing)
item_embeddings <- embed_items(all_items, model = model)
label_embeddings <- embed_labels(all_items, model = model)

# Five decimals keep every cosine to about 1e-5 and make the file smaller.
item_embeddings <- round(item_embeddings, 5)
label_embeddings <- round(label_embeddings, 5)

sentence_transformers <- reticulate::import("sentence_transformers")

example_embeddings <- list(
  items = item_embeddings,
  labels = label_embeddings,
  model = model,
  sentence_transformers_version = sentence_transformers$`__version__`,
  scaleoverlap_version = as.character(utils::packageVersion("scaleoverlap")),
  made_on = as.character(Sys.Date())
)
attr(example_embeddings$items, "model") <- NULL
attr(example_embeddings$labels, "model") <- NULL

output_folder <- file.path("dev", "example_embeddings")
dir.create(output_folder, showWarnings = FALSE)
saveRDS(
  example_embeddings,
  file.path(output_folder, "all-mpnet-base-v2.rds"),
  compress = "xz"
)
message(
  "Saved the embeddings of ", nrow(item_embeddings), " items and ",
  nrow(label_embeddings), " labels."
)
