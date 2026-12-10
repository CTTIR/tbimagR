# Spaghetti Plot

Shows individual patient trajectories over time with an optional
group-level smoother.

## Usage

``` r
plot_spaghetti(df, x, y, group, colour = NULL, smoother = TRUE, title = NULL)
```

## Arguments

- df:

  Data frame.

- x:

  Character. Column name for x-axis (numeric, e.g., days).

- y:

  Character. Column name for y-axis (numeric).

- group:

  Character. Column name for grouping (e.g., `"pat_id"`).

- colour:

  Character. Column name for colour aesthetic. Default `NULL`.

- smoother:

  Logical. Add group-level LOESS smoother. Default `TRUE`.

- title:

  Character. Plot title. Default `NULL`.

## Value

A ggplot2 object.

## Examples

``` r
df <- data.frame(
  pat_id = rep(c("TBI001", "TBI002", "TBI003"), each = 3),
  days_post_trauma = rep(c(5, 60, 180), times = 3),
  ventricle_ml = c(72, 68, 65, 70, 69, 66, 75, 70, 64),
  phase = rep(c("acute", "subacute", "chronic"), times = 3)
)
plot_spaghetti(df, x = "days_post_trauma", y = "ventricle_ml",
               group = "pat_id", colour = "phase", smoother = FALSE)
```
