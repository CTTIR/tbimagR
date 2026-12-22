# Following Lesions Over Time: Skull Stripping and Registration

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and
will resolve after publication.

In a patient with a contusion, CT is repeated the following day. Has the
contusion increased in size and, if so, in which region? To answer that
voxel by voxel, both scans must be in the same space: the head never
lies the same way twice in the scanner. This vignette shows the tools
for that, all in R:

1.  **Skull stripping** of head CT with
    [`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md);
2.  **Registration** of a follow-up scan to the baseline with
    [`register_images()`](https://cttir.github.io/tbimagR/reference/register_images.md),
    checked by eye with
    [`plot_checkerboard()`](https://cttir.github.io/tbimagR/reference/plot_checkerboard.md)
    and
    [`plot_difference()`](https://cttir.github.io/tbimagR/reference/plot_difference.md);
3.  **Longitudinal series** with
    [`register_longitudinal()`](https://cttir.github.io/tbimagR/reference/register_longitudinal.md)
    and a **change map** of new, stable and resolved lesion voxels with
    [`lesion_change_map()`](https://cttir.github.io/tbimagR/reference/lesion_change_map.md).

Registration uses the ‘RNiftyReg’ package (NiftyReg; Modat et al. 2014),
which is a suggested package: `install.packages("RNiftyReg")`.
SynthMorph, ANTs and ANTsPy can be used instead but are never needed;
see the last section.

``` r

library(tbimagR)
library(ggplot2)
```

## The example series

`tbimagR` ships a baseline CT with a small frontal contusion
(`ct_marshall2`) and a follow-up of the same synthetic patient
(`ct_marshall2_followup`). In the follow-up the contusion and its oedema
have grown, and the head was moved by a known rigid transform:

``` r

tbi_example_truth("movement")
#> # A tibble: 1 × 8
#>   variant          reference rot_x_deg rot_y_deg rot_z_deg trans_x_mm trans_y_mm
#>   <chr>            <chr>         <dbl>     <dbl>     <dbl>      <dbl>      <dbl>
#> 1 marshall2_follo… marshall2         4        -3         8          6         -9
#> # ℹ 1 more variable: trans_z_mm <dbl>
```

``` r

base <- read_image(tbi_example("ct_marshall2"))
fu <- read_image(tbi_example("ct_marshall2_followup"))
base_mask <- read_image(tbi_example("ct_marshall2", "mask"))
fu_mask <- read_image(tbi_example("ct_marshall2_followup", "mask"))
```

``` r

library(patchwork)
(plot_slice(base, base_mask, plane = "axial") + labs(title = "Day 0")) +
  (plot_slice(fu, fu_mask, plane = "axial") + labs(title = "Day 2")) +
  plot_layout(guides = "collect") &
  theme(legend.position = "bottom")
```

![Baseline and follow-up synthetic contusion scans before alignment,
with consistent lesion
colours.](longitudinal-registration_files/figure-html/series-1.png)

The slices do not match: the follow-up is tilted, so the same slice
number shows a different part of the brain.

## Skull stripping

[`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md)
finds the intracranial space of a head CT by thresholds and morphology
(after Muschelli et al. 2015): it keeps soft tissue between 0 and 100 HU
inside the skull, cuts the connections to the scalp, and grows back into
the haematomas next to the skull. It needs no external tool and takes
about a second.

``` r

brain <- ct_brain_mask(base)
brain
#> <tbi_image> 96 x 114 x 48 voxels of 2 x 2 x 4 mm; values 0 to 1
```

``` r

plot_montage(base, brain, n = 6, ncol = 3,
             labels = data.frame(label = 1, name = "brain"), alpha = 0.35) +
  labs(title = "Brain mask on the baseline CT")
```

![CT brain mask shown across six axial slices for visual
inspection.](longitudinal-registration_files/figure-html/strip-montage-1.png)

``` r

stripped <- skull_strip(base, brain, fill = -1024)
planes <- c("axial", "coronal", "sagittal")
wrap_plots(lapply(planes, function(p) plot_slice(base, plane = p) +
                    labs(subtitle = NULL)), nrow = 1) /
  wrap_plots(lapply(planes, function(p) plot_slice(stripped, plane = p) +
                      labs(title = NULL, subtitle = NULL)), nrow = 1)
```

![Axial, coronal and sagittal views compare the source CT and the
skull-stripped
image.](longitudinal-registration_files/figure-html/strip-planes-1.png)

Top: the CT. Bottom: after
[`skull_strip()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md).
Scalp, skull and air are gone; the brain keeps its HU values.

The mask has to include the haematomas, or their volumes would be cut.
On the three admission phantoms every lesion voxel in the soft-tissue
range lies inside the mask, including the epidural haematoma against the
skull:

``` r

cov <- do.call(rbind, lapply(c("ct_marshall2", "ct_marshall4", "ct_marshall6"),
  function(n) {
    ct <- read_image(tbi_example(n))
    les <- read_image(tbi_example(n, "mask"))
    b <- ct_brain_mask(ct)
    v <- lesion_volumes(les)
    v <- v[v$n_voxels > 0, ]
    v$covered <- vapply(v$label, function(l)
      mean(b$data[les$data == l] == 1), numeric(1))
    v$phantom <- n
    v[, c("phantom", "name", "volume_ml", "covered")]
  }))
cov
#> # A tibble: 5 × 4
#>   phantom      name   volume_ml covered
#>   <chr>        <chr>      <dbl>   <dbl>
#> 1 ct_marshall2 IPH         4.16   1    
#> 2 ct_marshall2 oedema      6.02   1    
#> 3 ct_marshall4 SDH        16.8    0.802
#> 4 ct_marshall6 EDH        39.0    0.939
#> 5 ct_marshall6 IVH         2.53   1
```

``` r

ggplot(cov, aes(covered, interaction(name, phantom, sep = "  "),
                colour = name)) +
  geom_segment(aes(x = 0, xend = covered), linewidth = 1.2) +
  geom_point(aes(size = volume_ml)) +
  scale_colour_lesion(guide = "none") +
  scale_x_continuous(labels = function(x) paste0(100 * x, "%"),
                     limits = c(0, 1)) +
  labs(x = "Lesion voxels inside the brain mask", y = NULL,
       size = "Volume (mL)") +
  theme_minimal()
```

![Fraction of each known synthetic lesion retained by the CT brain
mask.](longitudinal-registration_files/figure-html/coverage-plot-1.png)

Voxels the mask leaves out are the partial-volume rim of the haematomas
above 100 HU, where blood meets bone. Raise `brain_hu[2]` or `extra_mm`
when that matters. For MRI use
[`synthstrip_brain()`](https://cttir.github.io/tbimagR/reference/synthstrip_brain.md);
a learned CT alternative is
[`totalseg_brain_mask()`](https://cttir.github.io/tbimagR/reference/totalseg_bleed.md).

## Registration

[`register_images()`](https://cttir.github.io/tbimagR/reference/register_images.md)
aligns a moving image to a fixed one. Within one patient a rigid
registration (rotation and translation) is the right choice, because the
skull keeps its shape. For thin-slice clinical CT (512 x 512 x 300
voxels and more), add `estimate_mm = 2`: the transform is then estimated
on 2 mm copies and applied to the original images, which is several
times faster and changes the result very little.

``` r

reg <- register_images(fu, base, type = "rigid")
reg
#> <tbi_registration>: rigid registration with niftyreg
#> Fixed grid: 96 x 114 x 48 voxels of 2 x 2 x 4 mm
#> Rotation (degrees about x, y, z): -3.89, 2.53, -7.79
#> Translation (mm): 1.52, -1.41, -1.29
```

The recovered movement agrees with the known one (NiftyReg reports the
transform from the fixed to the moving image, so the signs are flipped):

``` r

truth <- tbi_example_truth("movement")
est <- affine_parameters(reg$affine)
mv <- data.frame(
  parameter = c("rotation x", "rotation y", "rotation z"),
  truth = c(truth$rot_x_deg, truth$rot_y_deg, truth$rot_z_deg),
  recovered = -unname(est$angles_deg)
)
ggplot(mv, aes(y = parameter)) +
  geom_segment(aes(x = truth, xend = recovered), colour = "grey60") +
  geom_point(aes(x = truth, colour = "known"), size = 4) +
  geom_point(aes(x = recovered, colour = "recovered"), size = 2.5) +
  scale_colour_manual(values = c(known = "grey30", recovered = "#D55E00"),
                      name = NULL) +
  labs(x = "Degrees", y = NULL) +
  theme_minimal()
```

![Estimated rigid movement compared with the known movement used to
create the follow-up
phantom.](longitudinal-registration_files/figure-html/movement-1.png)

### Checking a registration by eye

A checkerboard takes alternate tiles from the two scans. Before
registration the skull and the ventricles break at every tile border;
after it they run straight across.

``` r

plot_checkerboard(base, fu, tiles = 6) + labs(title = "Before") +
  plot_checkerboard(base, reg$image, tiles = 6) + labs(title = "After")
```

![Paired checkerboards compare alignment before and after registration
at the same anatomical
location.](longitudinal-registration_files/figure-html/checkerboard-1.png)

The difference image (day 2 minus day 0) shows the same. Before
registration the whole head outline appears twice. After registration,
and restricted to the brain mask from above, what remains is the true
change, the ring of new blood and oedema around the contusion in the
right frontal lobe, plus a thin rim at the edge of the mask where
interpolation blurs the skull.

``` r

s <- which.max(apply(base_mask$data == 3, 3, sum))
plot_difference(base, fu, slice = s) + labs(title = "Before") +
  plot_difference(base, reg$image, slice = s, mask = brain) +
  labs(title = "After, inside the brain mask") +
  plot_layout(guides = "collect") & theme(legend.position = "bottom")
```

![Paired CT difference maps show reduced skull-edge mismatch after
registration, using common intensity
limits.](longitudinal-registration_files/figure-html/difference-1.png)

## A longitudinal series

[`register_longitudinal()`](https://cttir.github.io/tbimagR/reference/register_longitudinal.md)
does this for a whole series: every scan goes to the reference scan, and
the lesion masks go along with nearest-neighbour interpolation so that
the labels stay labels.

``` r

series <- c("day-0" = tbi_example("ct_marshall2"),
            "day-2" = tbi_example("ct_marshall2_followup"))
masks <- c("day-0" = tbi_example("ct_marshall2", "mask"),
           "day-2" = tbi_example("ct_marshall2_followup", "mask"))
long <- register_longitudinal(series, masks)
#> Registering day-2 to day-0 (rigid, niftyreg)
long[, c("session", "is_reference", "rotation_deg", "translation_mm")]
#> # A tibble: 2 × 4
#>   session is_reference rotation_deg translation_mm
#>   <chr>   <lgl>               <dbl>          <dbl>
#> 1 day-0   TRUE                 0              0   
#> 2 day-2   FALSE                7.79           2.44
```

The volumes measured on the registered masks agree with those obtained
from the original masks. A large discrepancy would suggest registration
failure.

``` r

vols <- do.call(rbind, lapply(seq_len(nrow(long)), function(i) {
  v <- lesion_volumes(long$mask[[i]])
  v$session <- long$session[i]
  v[v$n_voxels > 0, c("session", "name", "volume_ml")]
}))
vols
#> # A tibble: 4 × 3
#>   session name   volume_ml
#>   <chr>   <chr>      <dbl>
#> 1 day-0   IPH         4.16
#> 2 day-0   oedema      6.02
#> 3 day-2   IPH         6.59
#> 4 day-2   oedema      9.25
contusion_progression(vols$volume_ml[vols$name == "IPH"][1],
                      vols$volume_ml[vols$name == "IPH"][2],
                      definition = "pct30")
#> [1] TRUE
#> attr(,"definition")
#> [1] "increase of at least 30% of the first volume"
```

### Where did the contusion grow?

[`lesion_change_map()`](https://cttir.github.io/tbimagR/reference/lesion_change_map.md)
classes each voxel as resolved (lesion only at baseline), stable (both)
or new (only at follow-up):

``` r

change <- lesion_change_map(long$mask[[1]], long$mask[[2]], label = 3)
change$summary
#> # A tibble: 1 × 8
#>   label baseline_ml followup_ml stable_ml new_ml resolved_ml change_ml  dice
#>   <int>       <dbl>       <dbl>     <dbl>  <dbl>       <dbl>     <dbl> <dbl>
#> 1     3        4.16        6.59      3.90   2.69       0.256      2.43 0.726
```

``` r

plot_montage(long$image[[2]], change$map, n = 6, ncol = 3,
             labels = change$labels, alpha = 0.75) +
  labs(title = "Contusion change, day 0 to day 2",
       subtitle = "on the registered day-2 CT, brain window")
```

![Six slices locate stable, new and resolved contusion voxels on the
registered follow-up
CT.](longitudinal-registration_files/figure-html/change-montage-1.png)

``` r

cs <- change$summary
bars <- data.frame(
  class = factor(c("resolved", "stable", "new"),
                 levels = c("resolved", "stable", "new")),
  ml = c(cs$resolved_ml, cs$stable_ml, cs$new_ml)
)
ggplot(bars, aes(ml, "IPH", fill = class)) +
  geom_col(width = 0.5) +
  scale_fill_lesion(name = NULL) +
  labs(x = "Volume (mL)", y = NULL,
       title = sprintf("Dice %.2f, change %+.1f mL", cs$dice, cs$change_ml)) +
  theme_minimal() +
  theme(legend.position = "bottom")
```

![Source-mask volumes of stable, new and resolved contusion in the
common reference
grid.](longitudinal-registration_files/figure-html/change-bars-1.png)

The contusion grew mainly at its rim, and almost none of the baseline
lesion has resolved: the typical picture of haemorrhagic progression.

## Other registration engines

`register_images(method = ...)` can also use SynthMorph (FreeSurfer
`mri_synthmorph`, Hoffmann et al. 2022), ANTs
(`antsRegistrationSyNQuick.sh`, Avants et al. 2008) or ANTsPy from
Python. They help for nonlinear registration between patients or to a
template. None is needed:

``` r

check_registration_tools(verbose = FALSE)
```

[`tbi_python()`](https://cttir.github.io/tbimagR/reference/tbi_python.md)
lists the Python packages usable by tbimagR or relevant to TBI imaging,
together with the corresponding R function:

``` r

tbi_python()[, c("package", "tbimagR", "r_alternative")]
#> # A tibble: 11 × 3
#>    package          tbimagR                                        r_alternative
#>    <chr>            <chr>                                          <chr>        
#>  1 pydicom          "extract_dicom_metadata(engine = \"pydicom\")… read_dicom_h…
#>  2 antspyx          "register_images(method = \"antspy\"), antspy… register_ima…
#>  3 TotalSegmentator "totalseg_bleed(), totalseg_brain(), totalseg… ct_brain_mas…
#>  4 blast-ct         "blastct_segment()"                            manual masks…
#>  5 nibabel          "reference only"                               read_image()…
#>  6 SimpleITK        "reference only"                               register_ima…
#>  7 dicom2nifti      "reference only"                               convert_dcm2…
#>  8 HD-BET           "reference only"                               synthstrip_b…
#>  9 nnunetv2         "reference only"                               none (train …
#> 10 monai            "reference only"                               none         
#> 11 torchio          "reference only"                               none
```

## References

Avants BB, Epstein CL, Grossman M, Gee JC (2008). Symmetric
diffeomorphic image registration with cross-correlation: evaluating
automated labeling of elderly and neurodegenerative brain. *Medical
Image Analysis* 12(1):26–41.
<https://doi.org/10.1016/j.media.2007.06.004>

Hoffmann M, Billot B, Greve DN, et al. (2022). SynthMorph: learning
contrast-invariant registration without acquired images. *IEEE
Transactions on Medical Imaging* 41(3):543–558.
<https://doi.org/10.1109/TMI.2021.3116879>

Modat M, Cash DM, Daga P, et al. (2014). Global image registration using
a symmetric block-matching approach. *Journal of Medical Imaging*
1(2):024003. <https://doi.org/10.1117/1.JMI.1.2.024003>

Muschelli J, Ullman NL, Mould WA, et al. (2015). Validated automatic
brain extraction of head CT images. *NeuroImage* 114:379–385.
<https://doi.org/10.1016/j.neuroimage.2015.03.074>
