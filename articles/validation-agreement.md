# Validation and Agreement: What the Numbers Establish

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and
will resolve after publication.

The evidence required depends on the question under investigation.
Synthetic fixtures allow geometry and implementation to be verified
against known values. Reference masks establish agreement on the
evaluated cohort. Independent clinical validation requires a separate
study design; neither passing tests nor a high correlation supplies it.

## A one-voxel boundary shift

``` r

a <- array(0L, c(20,20,10)); a[5:12,5:12,3:7] <- 1L
b <- array(0L, dim(a)); b[6:13,5:12,3:7] <- 1L
metrics <- segmentation_agreement(a,b,pixdim=c(1,1,2),max_points=Inf)
metrics
#> # A tibble: 1 × 17
#>    dice jaccard volume_a_ml volume_b_ml volume_diff_ml volume_diff_pct hd95_mm
#>   <dbl>   <dbl>       <dbl>       <dbl>          <dbl>           <dbl>   <dbl>
#> 1 0.875   0.778        0.64        0.64              0               0       1
#> # ℹ 10 more variables: hd_mm <dbl>, assd_mm <dbl>, nsd <dbl>,
#> #   tolerance_mm <dbl>, surface_method <chr>, surface_approximate <lgl>,
#> #   surface_points_a <int>, surface_points_b <int>, surface_total_a <int>,
#> #   surface_total_b <int>
```

These boundary measures use **unweighted surface-voxel centres** in
world millimetres. HD95 is the 95th percentile of pooled directed
nearest-neighbour distances. This is not an area-weighted surfel
definition. `max_points=Inf` uses every boundary point; finite limits
disclose subsampling through `surface_approximate` and the
available/used point counts. An empty mask has no surface: boundary
distances and surface Dice are `NA`; two empty masks have overlap Dice
1.

``` r

ia <- as_tbi_image(a,pixdim=c(1,1,2)); ib <- as_tbi_image(b,pixdim=c(1,1,2))
change <- lesion_change_map(ia,ib)
plot_slice(ia,change$map,slice=5,labels=change$labels,window="none")
```

![The synthetic shifted cuboid has a stable centre, one resolved edge
and one new edge. This makes the known one-millimetre displacement
visible.](validation-agreement_files/figure-html/shift-map-1.png)

## Recorded Seg-CQ500 method agreement

The following 51 pairs reproduce the **recorded 0.3.0 results at
e015697**: weighted ABC/2 versus voxel-count volume of the largest
connected component in each reference mask. These are retained
reference-mask measurements, not a rerun of the current development code
or evidence that these methods are interchangeable. The data contain
only derived measurements, without images or scan identifiers.

``` r

d <- read.csv(system.file("extdata", "validation", "segcq500-agreement.csv", package="tbimagR"))
d$mean_ml <- (d$voxel_ml+d$abc2_ml)/2
d$difference_ml <- d$abc2_ml-d$voxel_ml
bias <- mean(d$difference_ml)
limits <- bias+c(-1,1)*1.96*sd(d$difference_ml)
data.frame(n=nrow(d),bias_ml=bias,lower_ml=limits[1],upper_ml=limits[2])
#>    n  bias_ml  lower_ml upper_ml
#> 1 51 4.671297 -63.22125 72.56385
```

``` r

ggplot2::ggplot(d,ggplot2::aes(mean_ml,difference_ml)) +
  ggplot2::geom_hline(yintercept=limits,colour="#D55E00",linetype="dashed") +
  ggplot2::geom_hline(yintercept=bias,colour="#0072B2") +
  ggplot2::geom_point(colour="#0072B2",alpha=.8,size=2) +
  ggplot2::labs(x="Mean volume (mL)",y="ABC/2 minus voxel count (mL)",
                title="Inspect bias, spread and volume dependence",
                subtitle=sprintf("n = %d; bias %+.1f mL",nrow(d),bias)) + theme_tbi()
```

![Bland–Altman plot of 51 recorded Seg-CQ500 largest-component volume
pairs; the blue line is mean bias and dashed orange lines are
descriptive 95 percent limits of
agreement.](validation-agreement_files/figure-html/bland-altman-1.png)

The limits shown correspond to the descriptive mean ± 1.96 SD. They do
not represent confidence intervals. The spread increases for large
irregular lesions; inspect proportional bias and sampling uncertainty
before planning a new comparison. Correlation alone cannot quantify the
magnitude of disagreement.

The repository’s `validation/` runners now preserve attempted,
successful, failed and skipped cases, source hashes and environments in
a new run directory. They do not overwrite the recorded reference
summaries by default. Report the full run manifest with eligibility and
exclusions before replacing the values shown here. Parameter-tuning
cohorts must not be relabelled as independent held-out validation.

## Sources and scope

Seg-CQ500: Spahr et al. (2023), <doi:10.3389/fnimg.2023.1157565>. ABC/2:
Kothari et al. (1996), <doi:10.1161/01.str.27.8.1304>. Metric selection:
Maier-Hein et al. (2024), <doi:10.1038/s41592-023-02151-z>. The
repository validation report retains the data-access terms and the known
brain-mask failure cases. Restricted image data are not included in the
package.
