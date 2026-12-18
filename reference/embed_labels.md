# Turn the labels of the scales into embeddings

Runs a sentence-embedding model on the label of every scale: its
`construct`, the name a scale gives to what it measures.
[`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md)
sets the similarity of these labels beside the similarity of the items.
Use the same model as for the items, so that both similarities are
measured in the same way.

## Usage

``` r
embed_labels(bank, model = "sentence-transformers/all-mpnet-base-v2")
```

## Arguments

- bank:

  An item bank with a `construct` for every scale, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).

- model:

  The name of a sentence-transformers model on <https://huggingface.co>.
  The default is a widely used general-purpose model for English. For
  wording in several languages use a multilingual model such as
  `"sentence-transformers/paraphrase-multilingual-mpnet-base-v2"`, which
  places the languages in one space.

## Value

A numeric matrix with one row per construct, each once and in the order
of the bank, and one column per dimension of the embedding. The row
names are the constructs, and every vector has length 1. The attribute
`model` holds the name of the model.

## Details

Like
[`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md),
this runs on your computer, needs the R package reticulate (version 1.41
or later) and downloads the model on first use.

## See also

[`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md),
[`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md).

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs reticulate and, on the first call, a download of the model.
bank <- example_item_bank("wellbeing")
embeddings <- embed_items(bank)
label_embeddings <- embed_labels(bank)

pairs <- label_content_pairs(bank, embeddings, label_embeddings)
plot_label_against_content(pairs)
} # }
```
