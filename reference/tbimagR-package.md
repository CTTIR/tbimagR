# tbimagR: Traumatic Brain Injury Imaging Pipeline for CT and MRI Analysis

Building blocks for computed tomography (CT) and magnetic resonance
imaging (MRI) analysis in traumatic brain injury (TBI) research and
teaching. Provides the established CT classifications (Marshall,
Rotterdam, Helsinki and Stockholm scores; Marshall et al. (1991)
[doi:10.3171/sup.1991.75.1s.0s14](https://doi.org/10.3171/sup.1991.75.1s.0s14)
, Maas et al. (2005)
[doi:10.1227/01.neu.0000186013.63046.6b](https://doi.org/10.1227/01.neu.0000186013.63046.6b)
), haematoma volume by voxel count and by the ABC/2 rule (Kothari et al.
(1996)
[doi:10.1161/01.str.27.8.1304](https://doi.org/10.1161/01.str.27.8.1304)
), midline shift and ventricular indices from landmarks, contusion
progression, skull stripping of head CT, rigid, affine and nonlinear
registration of scans to follow lesions over time (via 'RNiftyReg'),
reader agreement, an imaging registry with TBI phases, quality-control
logs and plots of image slices with lesion masks. Optionally wraps the
tools 'BLAST-CT', 'SynthStrip', 'SynthSeg', 'SynthMorph', 'ANTs' and
'TotalSegmentator' and the Python package 'ANTsPy'; all core functions
work in R alone. Helps download open TBI datasets. Synthetic head CT
phantoms with known lesions let every example run without external tools
or patient data.

## See also

Useful links:

- <https://github.com/CTTIR/tbimagR>

- <https://cttir.github.io/tbimagR/>

- Report bugs at <https://github.com/CTTIR/tbimagR/issues>

## Author

**Maintainer**: R. Heller <raban.heller@uni-ulm.de>
([ORCID](https://orcid.org/0000-0001-8006-9742)) (affiliation: Ulm
University) \[copyright holder\]

Authors:

- R. Heller <raban.heller@uni-ulm.de>
  ([ORCID](https://orcid.org/0000-0001-8006-9742)) (affiliation: Ulm
  University) \[copyright holder\]
