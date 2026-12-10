# Validation on open data

These scripts check tbimagR functions against independent data. The data
are not part of the package and are never committed: each script reads
the original release from a path given in an environment variable,
extracts what it needs to a temporary folder, deletes it afterwards, and
writes only summary numbers with anonymised ids to `results/`.

The folder is excluded from the package build (`.Rbuildignore`).

## Data

Seg-CQ500 (Spahr et al. 2023, *Frontiers in Neuroimaging* 2:1157565,
doi:10.3389/fnimg.2023.1157565; Zenodo record 8063221): expert
segmentations of intracranial haemorrhage (CC BY 4.0) and brain masks for
51 head CTs of the CQ500 dataset (Chilamkurthy et al. 2018, *The Lancet*
392:2388–2396, doi:10.1016/S0140-6736(18)31645-3). The CQ500 CT images are
licensed CC BY-NC-SA 4.0; they are used here for non-commercial academic
validation only.

BHSD (Wu et al. 2023, MLMI 2023, LNCS 14348,
doi:10.1007/978-3-031-45673-2_15; `label_192.zip` from
huggingface.co/datasets/Wendy-Fly/BHSD): 192 head CTs from the RSNA 2019
challenge with voxel masks for five haemorrhage classes. The release
forbids commercial use and modification; it is used here unmodified for
academic validation only.

```sh
export TBIMAGR_BHSD_ZIP=/path/to/label_192.zip
Rscript validation/v3-bhsd-classes.R
export TBIMAGR_SEGCQ500_ZIP=/path/to/Seg-CQ500.zip
Rscript validation/v1-seg-cq500-volume.R
Rscript validation/v2-seg-cq500-brain-mask.R
```

## V1: haemorrhage volume, voxel count against ABC/2

`v1-seg-cq500-volume.R` compares the voxel volume of each expert mask
with `abc2_from_mask()`, with and without the Kothari slice weights, on
the whole mask and on its largest connected component (51 masks, median
volume 15.3 mL, median 2 components).

| Target | ABC/2 | Bias (mL) | 95 % limits of agreement (mL) | Median ratio | Spearman |
|---|---|---|---|---|---|
| Largest component | with slice weights | 4.7 | −63.2 to 72.6 | 0.85 | 0.99 |
| Largest component | without weights | 36.3 | −102.0 to 174.6 | 1.47 | 0.98 |
| Whole mask | with slice weights | 18.8 | −104.4 to 141.9 | 0.89 | 0.96 |
| Whole mask | without weights | 77.9 | −203.4 to 359.2 | 1.69 | 0.94 |

Since 0.3.0 the voxel size of gantry-tilted scans is the perpendicular
slice spacing from the affine (the header value overstated it by up to
2 %), which lowered the voxel volumes slightly against 0.2.0.

ABC/2 is defined for one haematoma. On the largest component, ABC/2 with
the Kothari slice weights ranks the haematomas almost exactly as the voxel
volume does (Spearman 0.99) and underestimates them by about 15 % in the
median. Without the slice weights it overestimates by about half. On
multifocal masks the bounding box of all foci inflates both versions, so
the voxel volume of `lesion_volumes()` should be preferred there.

## V2: CT brain mask against the Seg-CQ500 brain masks

`v2-seg-cq500-brain-mask.R` runs `ct_brain_mask()` with default settings
on the 51 CQ500 scans (full resolution, slice thickness 0.6–5.2 mm) and
compares it with the brain masks released with Seg-CQ500, and with the
expert haemorrhage masks. Median [IQR] over 51 scans:

| Measure | Result |
|---|---|
| Dice with the Seg-CQ500 brain mask | 0.983 [0.980, 0.984] (range 0.968–0.987) |
| Brain volume, `ct_brain_mask()` | 1353 mL [1225, 1451] |
| Brain volume, Seg-CQ500 mask | 1366 mL [1229, 1462] |
| Share of the Seg-CQ500 mask inside `ct_brain_mask()` | 0.981 [0.978, 0.981] |
| Volume in `ct_brain_mask()` outside the Seg-CQ500 mask | 20.6 mL [16.9, 23.4] |
| Share of haemorrhage voxels inside `ct_brain_mask()` | 1.000 [1.000, 1.000] |
| Seconds per scan (one CPU core) | 11.1 [9.7, 12.5] |

The threshold mask agrees closely with the learned mask; brain volumes
differ by about 1 %. Every haemorrhage lies inside it to at least 99 %
(lowest 0.992, a 2.8 mL haemorrhage).

Version 0.2.0 reached a Dice of 0.963 and was about 5 % smaller: its mask
was built on a 2 mm grid and stopped up to one grid block short of the
inner table, which cut thin extra-axial collections. Since 0.3.0 the mask
is grown at full resolution through tissue up to the inner table.

## V3: haemorrhage classes on BHSD

`v3-bhsd-classes.R` runs `ct_brain_mask()` on the 192 BHSD scans and
checks, per haemorrhage class, how much of each class lies inside the
mask; it also compares ABC/2 with the voxel volume of the largest
component per class, and records the volume `clean_lesion_mask()` would
remove (components below 0.01 mL). Median [IQR]:

| Class | n | Volume (mL) | Share inside brain mask | Fully inside (%) | Lowest share | ABC/2 ÷ voxel volume (with weights) | Spearman |
|---|---|---|---|---|---|---|---|
| EDH | 23 | 5.1 [2.2, 15.8] | 1.000 [1.000, 1.000] | 91.3 | 0.96 | 0.85 [0.75, 0.92] | 0.99 |
| IPH | 127 | 9.3 [2.3, 31.6] | 1.000 [1.000, 1.000] | 99.2 | 0.40 | 0.86 [0.77, 0.95] | 0.99 |
| IVH | 104 | 2.3 [0.6, 8.4] | 1.000 [1.000, 1.000] | 99.0 | 0.80 | 0.85 [0.77, 1.02] | 0.99 |
| SAH | 109 | 2.0 [0.9, 9.7] | 1.000 [1.000, 1.000] | 97.2 | 0.92 | 1.21 [0.92, 1.55] | 0.98 |
| SDH | 70 | 6.0 [2.3, 23.4] | 1.000 [1.000, 1.000] | 94.3 | 0.35 | 1.21 [0.98, 1.64] | 0.98 |

With 0.2.0 only 43 % of the epidural and 27 % of the subdural haematomas
were fully inside the mask (median share 0.98); the full-resolution step
of 0.3.0 closed that gap. The two lowest shares come from one scan that
covers only 24 mm of the head (the brain mask there is 193 mL) and from a
42 mL subdural haematoma of which 62 % is inside: part of it lies in a
region the mask treats as outside the skull. Check such cases visually.

ABC/2 with Kothari weights underestimates the compact classes (EDH, IPH,
IVH) by about 15 % and ranks them almost as the voxel volume does. It
overestimates crescent-shaped subdural and spread-out subarachnoid
haemorrhage by about 20 %; without the weights by 25–95 %. Components below
0.01 mL hold at most 0.04 % of the volume in any class, so
`clean_lesion_mask()` with its default does not change volumes in a
relevant way. Median time per scan 2.1 s (BHSD scans are mostly
5 mm slices).
