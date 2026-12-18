# Turn the wording of the items into embeddings

Runs a sentence-embedding model on the `item_text` of every item and
returns one vector per item, ready for
[`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md).
Two items whose wording is close in meaning get vectors that point in a
similar direction.

## Usage

``` r
embed_items(bank, model = "sentence-transformers/all-mpnet-base-v2")
```

## Arguments

- bank:

  An item bank whose `item_text` holds the wording of the items, see
  [`as_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md).
  Item ids must be unique across scales. Items without `item_text` are
  left out, with a message.

- model:

  The name of a sentence-transformers model on <https://huggingface.co>.
  The default is a widely used general-purpose model for English. For
  wording in several languages use a multilingual model such as
  `"sentence-transformers/paraphrase-multilingual-mpnet-base-v2"`, which
  places the languages in one space.

## Value

A numeric matrix with one row per item and one column per dimension of
the embedding. The row names are the item ids, and every vector has
length 1. The attribute `model` holds the name of the model.

## Details

The model runs on your computer. The wording is not sent anywhere, which
matters for instruments under copyright. The first call downloads the
Python library sentence-transformers and the model (several hundred
megabytes) and takes a few minutes; later calls use the stored copies.
This needs the R package reticulate (version 1.41 or later), which sets
up Python by itself.

Embed the original wording of the items, not a short label written by
the person who coded them: a label already carries the coder's reading
of the item. The example banks of this package hold such labels, so they
show how the function is used but are no test of their coding.

Computing the embeddings is the slow step, and the same model gives the
same vectors every time. Save the result with
[`saveRDS()`](https://rdrr.io/r/base/readRDS.html) and read it back with
[`readRDS()`](https://rdrr.io/r/base/readRDS.html) instead of computing
it again.

## If R crashes on Linux

On one Linux machine (R from conda, linked to OpenBLAS) R crashed inside
the default model, because PyTorch picked up R's copy of the linear
algebra library instead of its own. Running this line in a new R
session, before the first call of `embed_items()`, made PyTorch use its
own copy:
`reticulate::py_run_string("import os, sys; sys.setdlopenflags(os.RTLD_NOW | os.RTLD_DEEPBIND)")`.

## References

Reimers, N., & Gurevych, I. (2019). Sentence-BERT: Sentence embeddings
using Siamese BERT-networks. *Proceedings of EMNLP-IJCNLP 2019*,
3980-3990.
[doi:10.18653/v1/D19-1410](https://doi.org/10.18653/v1/D19-1410)

## See also

[`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md)
for what the embeddings are used for,
[`embed_labels()`](https://cyplessen.github.io/scaleoverlap/reference/embed_labels.md)
for the embeddings of the names of the constructs.

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs reticulate and, on the first call, a download of the model.
bank <- example_item_bank("depression")
embeddings <- embed_items(bank)
saveRDS(embeddings, "depression_embeddings.rds")

check <- check_embedding(bank, embeddings)
check$overview
} # }
```
