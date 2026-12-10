# Branding

`render.R` draws the tbimagR logo, a CTTIR v5 hex, entirely in R with the
shared CTTIR renderer bundled in `R/` and `design_tokens.csv` (from
CTTIR/.github `tools/branding`, via gaitR). The motif is an axial head CT with
a crescent-shaped subdural haematoma and the midline displaced away from it.

tbimagR uses the topic family `clinical` (Okabe-Ito `#D55E00`), like scimagR;
the drawn silhouette is the main cue that tells the packages apart.

```sh
Rscript tools/branding/render.R /path/to/review   # review copy
Rscript tools/branding/render.R --apply           # update man/figures
```

`--apply` writes the files listed in `assets.csv`. The name is set in the
installed JetBrains Mono ExtraBold, so rendering needs that font.
