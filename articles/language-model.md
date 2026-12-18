# Run the language model from R

The check of the coding against the wording
([`vignette("embedding-check")`](https://cyplessen.github.io/scaleoverlap/articles/embedding-check.md))
needs a number for how similar two items are in what they say.
scaleoverlap gets that number from a language model. This article
explains what kind of model it is, how R runs it, what happens on the
first call, and how to set it up, change it or replace it.

Nothing in this article is needed for the rest of the package. Coverage,
overlap, all four figures of the overlap and the app are plain R.

## What the model does, and what it does not

The model is a *sentence-embedding model* from the Python library
[sentence-transformers](https://www.sbert.net) (Reimers & Gurevych,
2019). It belongs to the same family of models as the large language
models (LLMs) behind chat assistants: both are transformers, trained on
large amounts of text. But it is much smaller (the default model has
about 110 million parameters), and it does only one thing: it reads a
piece of text and returns a list of numbers, its *embedding*. The
default model returns 768 numbers per item. Texts that mean similar
things get similar lists of numbers, and the cosine of two lists
measures how similar the two texts are.

- It does not write text, answer questions or follow instructions. There
  is no prompt.
- It does not know the coding, the scales or the constructs. That is the
  point: it gives a reading of the items that is independent of the
  person who coded them.
- It runs on your computer. The wording of the items is not sent to any
  company or server, which matters for instruments under copyright.
  There is no account, no API key and nothing to pay.
- It is deterministic: the same model gives the same numbers for the
  same text every time.

## How R runs a Python model

Sentence-embedding models are Python libraries, so scaleoverlap calls
Python from R through the R package
[reticulate](https://rstudio.github.io/reticulate/). You never leave R
and never write Python. Only two functions of the package do this:

- [`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
  embeds the wording of every item (the column `item_text` of the bank)
  and returns one row of numbers per item.
- [`embed_labels()`](https://cyplessen.github.io/scaleoverlap/reference/embed_labels.md)
  embeds the label of every scale (the column `construct`), for the
  comparison of labels with content.

Inside, both call `reticulate::py_require("sentence-transformers")`,
which declares the one Python library they need. reticulate (version
1.41 or later) then builds a Python environment that has it, by itself,
with the tool [uv](https://docs.astral.sh/uv/). You do not install
Python, conda or any Python library by hand.

## Set it up

1.  Install reticulate. It is suggested by scaleoverlap, not required,
    so it is not installed with the package.

    ``` r

    install.packages("reticulate")
    ```

2.  Embed the items. The first call does all the setting up and takes a
    few minutes; later calls take seconds.

    ``` r

    library(scaleoverlap)

    bank <- read_item_bank("my_items.csv")  # with the wording in item_text
    embeddings <- embed_items(bank)
    ```

3.  Keep the result. The same model gives the same vectors, so there is
    no need to compute them again.

    ``` r

    saveRDS(embeddings, "item_embeddings.rds")

    # In a later session, or in the script of a paper:
    embeddings <- readRDS("item_embeddings.rds")
    check <- check_embedding(bank, embeddings)
    ```

## What happens on the first call

The first call of
[`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
in a fresh setup downloads two sets of files and stores them, so that
later calls use the stored copies:

| What | From | Size | Stored in |
|----|----|----|----|
| uv, a Python and the library sentence-transformers with PyTorch | the Python package index (pypi.org) | several gigabytes on Linux, much less on a Mac or under Windows | the cache of uv and reticulate |
| The model, `all-mpnet-base-v2` by default | huggingface.co | about 420 megabytes | `~/.cache/huggingface/hub` |

On Linux, PyTorch from the Python package index brings libraries for
NVIDIA graphics cards, which the check does not need (5.8 gigabytes in
all on one Linux machine). The documentation of
[`reticulate::py_require()`](https://rstudio.github.io/reticulate/reference/py_require.html)
shows how to take the smaller version without them: run this once in the
session, before the first call.

``` r

Sys.setenv(UV_INDEX = "https://download.pytorch.org/whl/cpu")
```

A computer behind a firewall needs access to pypi.org and huggingface.co
for the first call (and to download.pytorch.org with the line above).
After that, the model can be used offline: set
`Sys.setenv(HF_HUB_OFFLINE = "1")` at the start of the session, so that
the model is not looked up online. A message from the model library
about “unauthenticated requests to the HF Hub” can be ignored: no
account is needed for public models.

The model runs on the processor; a graphics card is not needed. Once the
model is loaded, 300 items took two seconds on four processor cores.

## Choose a model

Any sentence-transformers model on
[huggingface.co](https://huggingface.co) can be named in `model`:

``` r

# The default: a widely used general-purpose model for English
embeddings <- embed_items(bank, model = "sentence-transformers/all-mpnet-base-v2")

# Items in more than one language: a multilingual model places all
# languages in one space, so a German and an English item can be compared
embeddings <- embed_items(
  bank,
  model = "sentence-transformers/paraphrase-multilingual-mpnet-base-v2"
)
```

- Embed the items and the labels with the same model, so that both
  similarities are measured in the same way.

- A model reads wording the way it was trained to read it. Check that a
  result holds with a second model before you rely on it.

- Name the model in a paper, together with the version of the Python
  library:

  ``` r

  attr(embeddings, "model")
  reticulate::import("sentence_transformers")$`__version__`
  ```

## Use a Python you already have

reticulate builds its own environment only if no other Python has been
chosen before. If you have set `RETICULATE_PYTHON`, activated a virtual
environment, or have one named `r-reticulate`, reticulate uses that
Python instead, and sentence-transformers has to be installed there:

``` r

reticulate::py_install("sentence-transformers")
```

To make reticulate use its own environment after all, set
`Sys.setenv(RETICULATE_PYTHON = "managed")` at the start of the session.
[`reticulate::py_config()`](https://rstudio.github.io/reticulate/reference/py_config.html)
shows which Python is in use. Once Python has started in an R session it
cannot be swapped: restart R to change it.

## Bring your own vectors

[`check_embedding()`](https://cyplessen.github.io/scaleoverlap/reference/check_embedding.md)
and
[`label_content_pairs()`](https://cyplessen.github.io/scaleoverlap/reference/label_content_pairs.md)
are plain R. They take any numeric matrix with one row per item and the
item ids as row names, however it was made. So you can make the vectors
in Python yourself:

``` python
# Python
import pandas as pd
from sentence_transformers import SentenceTransformer

items = pd.read_csv("my_items.csv").drop_duplicates("item_id")
model = SentenceTransformer("sentence-transformers/all-mpnet-base-v2")
vectors = model.encode(items["item_text"].tolist(), normalize_embeddings=True)
pd.DataFrame(vectors, index=items["item_id"]).to_csv("item_vectors.csv")
```

and read them in R:

``` r

vectors <- read.csv("item_vectors.csv", row.names = 1)
embeddings <- as.matrix(vectors)
check <- check_embedding(bank, embeddings)
```

The R package [text](https://r-text.org) is another way to run such
models from R. Embedding services of companies on the web work as well,
but they send the wording of the items to that company.

## If it does not work

- *“Computing embeddings needs the package reticulate”*: run
  `install.packages("reticulate")`.
- *“Computing embeddings needs reticulate 1.41 or later”*: update
  reticulate, then restart R.
- *Python cannot find sentence-transformers*: reticulate is using
  another Python (see “Use a Python you already have”).
- *R crashes inside the model on Linux*: on one Linux machine (R from
  conda, linked to OpenBLAS) PyTorch picked up R’s copy of the linear
  algebra library instead of its own. Running this line in a new R
  session before the first call of
  [`embed_items()`](https://cyplessen.github.io/scaleoverlap/reference/embed_items.md)
  solved it:
  `reticulate::py_run_string("import os, sys; sys.setdlopenflags(os.RTLD_NOW | os.RTLD_DEEPBIND)")`.
- *The download stops*: check access to pypi.org and huggingface.co.

## References

Reimers, N., & Gurevych, I. (2019). Sentence-BERT: Sentence embeddings
using Siamese BERT-networks. *Proceedings of EMNLP-IJCNLP 2019*,
3980-3990. <https://doi.org/10.18653/v1/D19-1410>
