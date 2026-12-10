# Cache Folder of tbimagR

The folder where
[`download_dataset()`](https://cttir.github.io/tbimagR/dev/reference/download_dataset.md)
puts downloads by default: `tools::R_user_dir("tbimagR", "cache")`.

## Usage

``` r
tbi_cache_dir()
```

## Value

Character. Path of the folder (it may not exist yet).

## Examples

``` r
tbi_cache_dir()
#> [1] "/home/runner/.cache/R/tbimagR"
```
