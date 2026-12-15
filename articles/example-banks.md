# The example item banks

The package ships three example item banks. Load one with
[`example_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/example_item_bank.md);
the CSV files behind them are in the folder `extdata` of the installed
package (`system.file("extdata", package = "scaleoverlap")`) and double
as examples of the input format of
[`read_item_bank()`](https://cyplessen.github.io/scaleoverlap/reference/read_item_bank.md):
one row per link between an item and a content domain.

``` r

library(scaleoverlap)
```

``` r

bank_names <- c("depression", "depression_llm", "wellbeing")

# One line per bank: how many scales, items and domains it holds.
bank_sizes <- lapply(bank_names, function(bank_name) {
  bank <- example_item_bank(bank_name)
  data.frame(
    bank = bank_name,
    scales = length(unique(bank$scale)),
    items = length(unique(paste(bank$scale, bank$item_id))),
    domains = length(unique(bank$domain))
  )
})
knitr::kable(do.call(rbind, bank_sizes))
```

| bank           | scales | items | domains |
|:---------------|-------:|------:|--------:|
| depression     |      8 |   143 |      52 |
| depression_llm |      1 |    25 |      22 |
| wellbeing      |      8 |    75 |      38 |

| column | meaning |
|----|----|
| `item_id` | identifies the item within its scale |
| `scale` | the questionnaire the item belongs to |
| `construct` | what the scale is meant to measure (wellbeing file only) |
| `item_text` | a short label or paraphrase of the item, never the original wording |
| `domain` | the content domain the item is coded to |
| `direct` | `TRUE` if the item is specifically about the domain, `FALSE` if the domain is one part of a broader item; empty cells are filled by the rule in [`?as_item_bank`](https://cyplessen.github.io/scaleoverlap/reference/as_item_bank.md) |

## Status of the codings

With one exception the codings are **illustrative**. They were written
for this package to have realistic data to draw, and they are judgement
calls by one coder. They are not a published content analysis and should
not be cited as one. The exception is the seven scales of Fried (2017),
see below.

- `depression_items.csv`: PHQ-9, BDI-II (called BDI), HRSD-17, CES-D,
  IDS-30, QIDS-16, MADRS, SDS.
  - For the seven scales analysed by Fried (2017), all but the PHQ-9,
    the coding is the one published in the supplement of that paper: the
    domain names are the 52 symptom labels of its Figure 1, and for
    every scale the set of symptoms and the split into specific
    (`direct = TRUE`) and compound (`direct = FALSE`) equal its
    Matrix A. A test checks the bank against Tables 1 to 3 of the paper.
  - The supplement is coded per scale, not per item. Which item of a
    scale carries a symptom is our assignment.
  - The PHQ-9 was not part of that analysis. It is our coding in the
    same vocabulary, following how the QIDS items on the same criteria
    are coded.
  - `item_text` holds a short content label written for this package,
    not the wording of the instrument. Positively worded items are
    marked “(reverse-keyed)”.
  - The paper reported a mean overlap of 0.36 for the seven scales. The
    corrigendum (Fried, 2020, <doi:10.1016/j.jad.2019.05.029>) corrects
    it to 0.41: the zero diagonal of the 7 x 7 matrix had been part of
    the average. The package gives 0.41, and the test also checks the
    corrected mean overlap of each scale.
  - Eiko Fried agreed on 2026-12-11 that the coding may be redistributed
    in this package. The pairwise Jaccard indices of the bank equal the
    corrected matrix of the correction note on OSF
    (<https://osf.io/zs2cn/>), and so do the mean overlaps per scale and
    in total (0.41).
- `depression_llm_items.csv`: 25 language-model-written items, coded to
  the same domain names as the depression bank.
- `wellbeing_items.csv`: SWLS, SHS, WHO-5, WEMWBS, Flourishing Scale,
  MLQ, Psychologically Rich Life Questionnaire, BFI-2 Openness.
  `item_text` holds a short content label for each item (2026-12-11; it
  held close paraphrases before), not the original wording.

Before any of this goes into a paper: check item lists and wording
against the original instruments, have the items coded by two people,
and check the licence of each instrument before publishing item texts.
