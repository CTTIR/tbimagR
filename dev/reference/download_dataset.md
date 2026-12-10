# Download an Open Dataset

Downloads a dataset of
[`tbi_datasets()`](https://cttir.github.io/tbimagR/dev/reference/tbi_datasets.md)
that can be fetched without registration, into a cache folder. For
datasets that need registration, an agreement or an application, it
prints how to get access and returns `NA`: `tbimagR` never downloads
data on the user's behalf that requires accepting terms.

## Usage

``` r
download_dataset(id, dest = tbi_cache_dir(), overwrite = FALSE)
```

## Arguments

- id:

  Character. Dataset `id` from
  [`tbi_datasets()`](https://cttir.github.io/tbimagR/dev/reference/tbi_datasets.md).

- dest:

  Character. Folder to download into. Default
  [`tbi_cache_dir()`](https://cttir.github.io/tbimagR/dev/reference/tbi_cache_dir.md).

- overwrite:

  Logical. Download again if the file exists. Default `FALSE`.

## Value

The path of the downloaded file, or `NA` (invisibly) when the dataset
cannot be downloaded directly.

## Details

OpenNeuro datasets are folders of many files; `download_dataset()`
prints the command to fetch them with the OpenNeuro or AWS command-line
tools instead of downloading them itself.

Downloads can be large (see `download_size_mb`); for patient data, store
them where your institution's data protection rules allow.

## Examples

``` r
# Datasets with an application process only print how to get access:
download_dataset("center-tbi")
#> ℹ CENTER-TBI cannot be downloaded directly.
#>   Access: study plan proposal and data use agreement.
#>   Licence: DUA; no redistribution.
#>   See <https://www.center-tbi.eu/data>.

if (FALSE) { # \dontrun{
# About 1 MB: the CC0 CT atlas
download_dataset("miplab-ncct-atlas")
} # }
```
