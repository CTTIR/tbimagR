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

```sh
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
| Largest component | with slice weights | 5.4 | −58.5 to 69.3 | 0.85 | 0.99 |
| Largest component | without weights | 37.5 | −102.7 to 177.6 | 1.46 | 0.98 |
| Whole mask | with slice weights | 19.5 | −101.2 to 140.3 | 0.90 | 0.96 |
| Whole mask | without weights | 79.1 | −202.5 to 360.7 | 1.70 | 0.94 |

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
| Dice with the Seg-CQ500 brain mask | 0.963 [0.960, 0.965] (range 0.951–0.969) |
| Brain volume, `ct_brain_mask()` | 1330 mL [1175, 1400] |
| Brain volume, Seg-CQ500 mask | 1399 mL [1241, 1479] |
| Share of the Seg-CQ500 mask inside `ct_brain_mask()` | 0.939 [0.937, 0.942] |
| Volume in `ct_brain_mask()` outside the Seg-CQ500 mask | 13.9 mL [10.3, 18.3] |
| Share of haemorrhage voxels inside `ct_brain_mask()` | 0.999 [0.991, 1.000] |
| Seconds per scan (one CPU core) | 12.4 [9.8, 15.8] |

The threshold mask agrees closely with the learned mask and is about 5 %
smaller: it leaves out a thin layer at the brain surface where partial
volume with bone pushes voxels above 100 HU. Almost all haemorrhage lies
inside it; in the worst scan 86 % of a 2.8 mL haemorrhage did (four scans
below 93 %). Where haematoma volume next to the skull matters, check the
mask visually or raise `brain_hu[2]` or `extra_mm`.
