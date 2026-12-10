# Check the Optional Registration Tools

Reports which registration engines are installed. NiftyReg (the
'RNiftyReg' R package) is the default engine of
[`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md);
the others are optional.

## Usage

``` r
check_registration_tools(
  python = Sys.getenv("PYTHON_BIN", "python3"),
  verbose = TRUE
)
```

## Arguments

- python:

  Character. Python executable for ANTsPy.

- verbose:

  Logical. Print the result. Default `TRUE`.

## Value

Tibble with `engine`, `available`, `kind` (R package, command line,
Python) and `install` (how to get it).

## Examples

``` r
check_registration_tools(verbose = FALSE)
```
