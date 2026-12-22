# A Reproducible Study: Registry, QC and Export

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and
will resolve after publication.

For each study result, report the denominator, the decisions underlying
the analysis and the provenance of the data. The example uses the
fictional registry supplied with the package. No patient images are
required.

## Start with coverage

``` r

registry <- validate_registry(system.file("extdata", "example_registry.csv", package="tbimagR"))
#> ✔ Registry validation passed.
plot_coverage(registry)
```

![Fictional registry coverage by patient and session; tile colours
identify CT or MRI and numbers show artefact
grade.](study-workflow_files/figure-html/coverage-1.png)

Separate acquisition eligibility from segmentation acceptance. The
analysis is restricted to CT scans with a known artefact grade of at
most one.
[`filter_evaluable()`](https://cttir.github.io/tbimagR/reference/filter_evaluable.md)
preserves missing grades for compatibility; the explicit `!is.na()`
below makes this study’s eligibility rule visible.

``` r

ct <- filter_evaluable(registry, max_artifact=1, modalities="CT", verbose=FALSE)
ct <- ct[!is.na(ct$artifact_grade), ]
log_exclusion("Eligible CT", nrow(registry), nrow(ct), "CT, known artefact grade <= 1")
#> # A tibble: 1 × 5
#>   step        n_before n_after n_excluded reason                       
#>   <chr>          <int>   <int>      <int> <chr>                        
#> 1 Eligible CT        8       4          4 CT, known artefact grade <= 1
```

## Apply recorded QC decisions

The synthetic decisions deliberately include an unacceptable mask and a
pending case. A QC directory or an image file does not establish
approval.

``` r

qc <- data.frame(pat_id=ct$pat_id[1:3], session=ct$session[1:3],
                  rater="reader-1", seg_type="lesion",
                  quality=c("good", "poor", "acceptable"))
result <- apply_qc(ct, qc, seg_type="lesion")
result$summary
#> # A tibble: 1 × 4
#>   attempted included excluded pending
#>       <int>    <int>    <int>   <int>
#> 1         4        2        2       1
result$decisions[, c("pat_id", "session", "qc_quality", "qc_reason")]
#> # A tibble: 4 × 4
#>   pat_id session qc_quality qc_reason       
#>   <chr>  <chr>   <chr>      <chr>           
#> 1 TBI001 ses-01  good       accepted        
#> 2 TBI001 ses-02  poor       quality_excluded
#> 3 TBI002 ses-01  acceptable accepted        
#> 4 TBI003 ses-01  NA         pending
```

Ambiguous duplicate decisions are rejected. Select a rater or resolve an
adjudicated decision first. Pending cases remain in the decision table
and the reported denominator.

``` r

flow <- data.frame(stage=factor(c("Registry", "Eligible CT", "QC included"),
                                levels=c("Registry", "Eligible CT", "QC included")),
                    n=c(nrow(registry), nrow(ct), nrow(result$included)))
ggplot2::ggplot(flow, ggplot2::aes(stage,n)) +
  ggplot2::geom_col(fill="#0072B2", width=.6) +
  ggplot2::geom_text(ggplot2::aes(label=n), vjust=-.5, size=4.5) +
  ggplot2::scale_y_continuous(expand=ggplot2::expansion(mult=c(0,.15))) +
  ggplot2::labs(x=NULL,y="Sessions",title="Every inclusion decision changes the denominator") + theme_tbi()
```

![A denominator chart retains all fictional registry sessions, eligible
CT sessions and QC-included sessions, with counts printed above each
bar.](study-workflow_files/figure-html/denominator-1.png)

## Measure and export one teaching case

``` r

mask <- tbi_example("ct_marshall4", "mask")
lesion_volumes(mask)
#> # A tibble: 6 × 6
#>   label name   n_voxels volume_ml n_components largest_ml
#>   <int> <chr>     <int>     <dbl>        <int>      <dbl>
#> 1     1 EDH           0       0              0        0  
#> 2     2 SDH        1047      16.8            1       16.8
#> 3     3 IPH           0       0              0        0  
#> 4     4 IVH           0       0              0        0  
#> 5     5 SAH           0       0              0        0  
#> 6     6 oedema        0       0              0        0
derivatives <- tempfile("study-derivatives-")
files <- export_bids_derivatives(mask, pat_id="teaching04", session="01",
                                  out_dir=derivatives)
basename(files)
#> [1] "sub-teaching04_ses-01_space-orig_desc-lesion_dseg.nii.gz"
#> [2] "sub-teaching04_ses-01_space-orig_desc-lesion_dseg.tsv"   
#> [3] "sub-teaching04_ses-01_space-orig_desc-lesion_dseg.json"  
#> [4] "dataset_description.json"
unlink(derivatives, recursive=TRUE)
```

Derivative export refuses existing files by default and detects
collisions between sanitized identifiers. Explicit replacement requires
the original entity identity to match. Keep the label table,
source-space definition and run receipt with the exported image.

[`tbi_plan_pipeline()`](https://cttir.github.io/tbimagR/reference/tbi_run_pipeline.md)
is the descriptive name for the existing
[`tbi_run_pipeline()`](https://cttir.github.io/tbimagR/reference/tbi_run_pipeline.md)
planner. Neither executes the steps. The status helper reports file
presence; use actual tool receipts and
[`apply_qc()`](https://cttir.github.io/tbimagR/reference/apply_qc.md)
decisions when constructing a completed analysis cohort.
