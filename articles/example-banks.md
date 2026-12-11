# The example item banks

The package ships five example item banks. Load one with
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

bank_names <- c("depression", "depression_update", "depression_llm",
                "wellbeing", "masculinity")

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

| bank              | scales | items | domains |
|:------------------|-------:|------:|--------:|
| depression        |      8 |   143 |      52 |
| depression_update |     18 |   313 |      74 |
| depression_llm    |      1 |    25 |      22 |
| wellbeing         |      8 |    75 |      38 |
| masculinity       |      9 |   173 |      51 |

| column | meaning |
|----|----|
| `item_id` | identifies the item within its scale |
| `scale` | the questionnaire the item belongs to |
| `construct` | what the scale is meant to measure (wellbeing, depression update and masculinity files) |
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
- `depression_update_items.csv`: the eight scales of
  `depression_items.csv`, unchanged, plus the PROMIS Depression item
  bank v1.0 (28 items), the Male Depression Risk Scale (MDRS-22, 22
  items), the Gotland Male Depression Scale (GMDS, 13 items) and eight
  self-report scales used in trials of psychotherapy (see below). It is
  the data of a paper in preparation. How the first three new scales
  were coded:
  - The rule of Fried (2017): an item is the same symptom as an item of
    another scale when it is worded roughly alike or roughly opposite.
    Content without a match becomes a new domain.
  - PROMIS adds five domains: Helplessness, Social withdrawal, Feeling
    distant from others, Feeling overwhelmed and Emotional exhaustion.
  - The MDRS-22 adds five domains, one per subscale without a match:
    Emotional suppression, Alcohol use, Drug use, Risk-taking, Anger and
    aggression. Its somatic items go to Gastrointestinal and Somatic
    complaints.
  - The GMDS adds five domains: Stress, Overactivity, Change in
    behaviour, Self-pity and Family history.
  - The MDRS-22 was coded from its German version, the GMDS from its
    English version.
  - `construct` is “Male-typical depression” for the MDRS-22 and the
    GMDS and “Depression” for all other scales.
  - This is a first pass by one coder. The judgement calls that could
    have gone the other way are listed in the appendix of that paper.
  - Added on 2026-12-03: seven self-report instruments of Table 1 of
    Miguel et al. (2025, <doi:10.1017/S2045796025000095>) that the bank
    did not hold. That meta-analysis pooled the instruments of 91 trials
    of psychotherapy for depression; nine others of its table (HRSD,
    MADRS, IDS, QIDS, BDI-II, PHQ-9, CES-D, SDS, PROMIS) were already
    here. With them the file holds eighteen scales, 313 items and 74
    domains. The depression scale of the MMPI, also in that table, is
    not in the bank: it was an outcome in one trial only and was built
    by empirical keying.
    - BDI-I: the Beck Depression Inventory of 1961, 21 items. The
      content was read in the amended version of 1978 (same 21 topics in
      the same order), not in the form of 1961.
    - GDS: Geriatric Depression Scale, the 30-item version. Whether the
      trials used 30 or 15 items is not known.
    - EPDS: Edinburgh Postnatal Depression Scale, 10 items.
    - SCL-90-D: the 13 items of the Depression dimension of the SCL-90.
      Some of the trials may have used the 20-item SCL-20 instead.
    - HADS-D: the seven depression items of the Hospital Anxiety and
      Depression Scale, with their numbers in the full scale.
    - IDAS-D: the 20 items of the General Depression scale of the
      Inventory of Depression and Anxiety Symptoms, with the item
      numbers of the IDAS-II.
    - BASIS-24-D: the six items of the Depression and Functioning
      subscale of the BASIS-24.
  - The seven scales added seven domains: Body image (BDI-I), Life
    satisfaction, Boredom, Intrusive thoughts and Memory problems (GDS),
    Feeling trapped (SCL-90-D) and Daily functioning (BASIS-24-D).
  - Sources, fit and the alternatives for every item are in the coding
    sheet kept with the paper drafts, not in this repository. This is a
    first pass by one coder (a language model), read at the sources
    named there.
- `depression_llm_items.csv`: 25 language-model-written items, coded to
  the same domain names as the depression bank.
- `wellbeing_items.csv`: SWLS, SHS, WHO-5, WEMWBS, Flourishing Scale,
  MLQ, Psychologically Rich Life Questionnaire, BFI-2 Openness.
  `item_text` holds a short content label for each item (2026-12-11; it
  held close paraphrases before), not the original wording.
- `masculinity_items.csv`: nine scales used in research on traditional
  masculinity ideology, 173 items coded to 51 domains. A first pass by
  one coder (2026-12-01). `item_text` holds a short content label
  written for this package, not the wording of the instrument.
  - The scales and where their items were read:
    - CMNI-30, Conformity to Masculine Norms Inventory, 30 items
      (Levant, McDermott, Parent, Alshabani, Mahalik & Hammer, 2020,
      Journal of Counseling Psychology, 67; PMID 32011153). Coded item
      by item from a German version, with the item numbers of that
      version. Reverse-keyed items are marked “(reverse-keyed)” and
      coded to the domain they are about, as in the depression banks.
    - MRNI-SF, Male Role Norms Inventory Short Form, 21 items (Levant,
      Hall & Rankin, 2013, <doi:10.1037/a0031545>). Items and numbering
      from the EMERGE listing of the scale.
    - GRCS-SF, Gender Role Conflict Scale Short Form, 16 items (Wester,
      Vogel, O’Neil & Danforth, 2012, <doi:10.1037/a0025550>). Items and
      numbering from the EMERGE listing; other papers number the items
      differently.
    - GRDS, Gender Role Discrepancy and Discrepancy Stress, 10 items
      (Reidy, Brookmeyer, Gentile, Berke & Zeichner, 2016,
      <doi:10.1007/s10508-014-0413-0>). Items 1 to 5 are the discrepancy
      items, items 6 to 10 the discrepancy stress items. EMERGE lists
      them as two scales of five; the numbering 6 to 10 is ours.
    - PMB, Precarious Manhood Beliefs, the four-item version (Bosson et
      al., 2021, <doi:10.1177/0022022121997997>), in the order of that
      paper.
    - MSEN-25, Masculine Sexual Entitlement Norms scale, 25 items
      (Raines, 2019, doctoral dissertation, University of
      Wisconsin-Madison, Table 4.4). The item ids carry the item numbers
      of that table.
    - Man Box, Man Box Scale, the 15 items retained by Hill et
      al. (2020, <doi:10.1016/j.ypmed.2020.106185>), read from Table 2
      of the author manuscript. The item ids carry the numbers of the
      17-item list of that table, so 12 and 13 are missing. The EMERGE
      listing shows a different set of 15 items; it was not used.
    - TMS-28, Toxic Masculinity Scale, 28 items in four factors (Sanders
      et al., 2024, <doi:10.3390/bs14111096>, CC BY 4.0). The paper
      prints 35 items and no separate list of the final 28; the 28 are
      the items of its Table A1. The item ids carry the numbers of the
      35-item table.
    - GEM, Gender Equitable Men Scale, 24 items (Pulerwitz & Barker,
      2008, <doi:10.1177/1097184X06298778>). Items and numbering from
      the EMERGE listing of the Brazil version: 1 to 17 are the
      inequitable norms, 18 to 24 the equitable norms, marked
      “(equitable item)”.
  - The rule is the one of the depression update: two items are the same
    domain when they are worded roughly alike. Content without a match
    becomes a domain of its own.
  - `construct` holds what each scale names as its construct, so the
    nine scales have nine constructs. The alternative, one construct for
    all nine, would treat them as measures of the same thing.
  - Judgement calls that could have gone the other way:
    - CMNI-30 item 16 (getting his own way) belongs to the Winning
      subscale and is coded as a domain of its own, “Getting his own
      way”. With “Winning” the scale would have ten domains instead of
      eleven; with “Being the leader” it would share a fourth domain
      with the MRNI-SF.
    - CMNI-30 item 14 (dating more than one person at a time) is coded
      as “Many sexual partners” with the other two Playboy items.
    - MRNI-SF item 16 (a man as president) is coded with the Power over
      Women subscale of the CMNI-30 as “Men in charge of women”, items
      17 and 18 as “Being the leader”.
    - GRCS-SF item 6 (more successful than others) is a compound of
      “Superiority over others” and “Status and importance”. Item 13
      (finding time to relax) is a domain of its own, not “Work
      interfering with life”.
    - Three domains on homosexuality are kept apart: “Not being seen as
      gay” (CMNI-30), “Rejection of sexual minorities” (MRNI-SF) and
      “Discomfort with closeness between men” (GRCS-SF). Merged, they
      would raise the overlap of these three scales.
    - “Constant desire for sex” and “Many sexual partners” hold both
      norms (what a man should do, MRNI-SF and CMNI-30) and essentialist
      beliefs (what men are like by nature, MSEN-25). The MSEN-25 items
      are compounds with “Biological basis of male sexuality”.
    - MSEN-25 items 14 and 30 belong to the Sexual Deception and
      Pressure subscale and are coded as “Entitlement to sex”. Item 7
      (provocative dress) is coded as “Minimizing sexual harassment”,
      item 5 (rating attractiveness) as a domain of its own.
    - “Emotional restriction” holds a norm (MRNI-SF), a self-description
      (CMNI-30) and an experienced difficulty (GRCS-SF). The coding is
      about content, not about the stance of the item.
    - Man Box item 1 (a man who talks about his worries) and GEM item 24
      (a male friend to talk to about problems, opposite wording) are
      coded as “Emotional restriction”. GEM item 24 could also be
      “Discomfort with closeness between men”.
    - Man Box item 5 (not fighting back) and GEM item 14 (defending his
      reputation with force) are a domain of their own, “Fighting back
      when provoked”, not “Violence”. Man Box item 7 (acting strong when
      scared) is “Toughness”, not “Emotional restriction”.
    - Final say and final word at home (Man Box 15, GEM 10), the man
      deciding about sex (GEM 1) and men not working for women (TMS-28
      item 16) are coded with “Men in charge of women”. GEM item 1 could
      also be “Entitlement to sex”.
    - Men needing sex more than women (GEM 3) is “Constant desire for
      sex”. Cheating as natural for men (TMS-28 item 15) is a compound
      of “Infidelity” and “Biological basis of male sexuality”, like the
      MSEN-25 items on what men are like by nature.
    - TMS-28 item 31 (a refused advance as a challenge) is “Sexual
      deception and pressure”. Item 20 (masculine pronouns) is “Gender
      is binary”. Items 24 to 27 are one domain, “Ignoring pain and
      illness”; item 26 (refusing to see a doctor) could be “Not asking
      for help”.
    - The two Man Box items on looks (8 and 16) are one domain,
      “Appearance and grooming”, although one says that looks matter and
      the other that caring about them is unmanly.
  - A second, independent coding by the same language model (2026-12-02)
    agrees on 170 of the 173 items. It, the codebook with a definition
    of each domain, and the list of items to decide are in kept with the
    paper drafts, not in this repository. It does not replace coding by
    two people.
  - Still to do: record which German translation of the CMNI-30 was used
    and check the coding against the English original; check the item
    numbering of the MRNI-SF and the GRCS-SF against the original
    papers; check the primary references of the GRDS and the MSEN (a
    journal article of the MSEN was not found); check the Man Box and
    GEM items against the original publications; check the licences, the
    CMNI in particular.

Before any of this goes into a paper: check item lists and wording
against the original instruments, have the items coded by two people,
and check the licence of each instrument before publishing item texts.
