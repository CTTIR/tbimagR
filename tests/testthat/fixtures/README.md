# Independent numerical fixtures

`ct-score-boundaries.csv` contains constructed cases, not patient data. Expected classifications and points were specified from the published category table before evaluating package outputs: Thelin et al., PLOS Medicine 2017, [Table 1](https://doi.org/10.1371/journal.pmed.1002368.t001). Rotterdam cases assume an epidural lesion is present and neither IVH nor tSAH is present, so the table isolates shift/cistern contributions. Marshall assumes no evacuation; the source table groups V/VI, while the package's original six-class convention distinguishes them using evacuation status.

The table places exactly 5 mm on the lower side of the shift threshold and exactly 25 mL on the lower side of the mass threshold. The article's introductory prose uses a different inequality for shift; the fixtures follow the explicit scoring table. This is a declared interpretation, not a new clinical validation. Original classification references remain in the function documentation.

The [2023 correction](https://doi.org/10.1371/journal.pmed.1004320) concerns removal of an incorrectly included supporting file; it does not revise this table. Marshall is retained as a nominal factor, consistent with the article's analysis and discussion.
