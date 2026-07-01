# VOC–Pollinator Correlation Explorer

> **Portfolio demonstration — synthetic data.** The VOC abundance measurements, pollinator-visit counts, and precomputed Spearman correlations shipped here are invented values generated to match the original study's schema — they represent no real plants, chemical measurements, or field observations. This is a portfolio piece, not a real dataset.


An interactive [Shiny](https://shiny.posit.co/) application for exploring statistical associations between floral **volatile organic compounds (VOCs — i.e. scent chemistry)** and **insect-pollinator visitation** across wild and domesticated Brassicaceae crops. The app surfaces thousands of precomputed Spearman rank correlations (VOC × pollinator guild × observation period) with multiple-testing-corrected significance, and lets the user filter, rank, and visualize them — drilling from overall patterns down to individual chemical classes, plant species, domestication status, and single compounds. It is built around field data from 177 plots spanning three Brassicaceae taxa (*Raphanus*, *Sinapis*, *Brassica napus*) measured under wild vs. domesticated conditions.

## Live demo

▶ **[Launch the app](https://n248wr-efrat-dener.shinyapps.io/voc-pollinator/)**

![voc-pollinator](https://raw.githubusercontent.com/efratde/efratde/main/assets/screenshots/voc-pollinator.png)

## Features

The app is organized into five tabs:

- **Overall Correlations** — Sortable, searchable table of every VOC × pollinator × time-period Spearman correlation, with filters for VOC class, pollinator, time period, an "FDR < 0.05 significant only" toggle, and a minimum |r| slider. Selecting a row renders a scatter plot with a fitted regression line.
- **VOC Class Heatmap** — Class-level heatmap of aggregated VOC-class vs. pollinator correlations, with a pollinator-subset selector (totals, morning, early/late afternoon) and a table of significant class-level associations.
- **By Species** — Per-species correlation summaries (mean r, count of significant hits), a ranked correlation table, and a per-pollinator mean-correlation bar chart for the selected plant species.
- **Wild vs Domesticated** — Side-by-side distributions of correlation strength for wild vs. domesticated plants, plus a ranked table of the strongest significant associations by domestication status.
- **VOC Explorer** — Single-compound view: pick any VOC and pollinator metric, color points by species or domestication, and inspect that compound's correlations against every pollinator guild.

## Run locally

Requires R (≥ 4.0) with the `shiny`, `tidyverse`, and `DT` packages.

```r
# install dependencies (once)
install.packages(c("shiny", "tidyverse", "DT"))

# from the repository root
shiny::runApp(".")
```

To redeploy to shinyapps.io:

```r
install.packages("rsconnect")
rsconnect::deployApp(".")
```

## Methods

Associations are quantified with **Spearman rank correlation** between per-plot VOC relative abundance and pollinator-visit counts. Correlations are computed separately for each observation period (Morning, Early Afternoon, Late Afternoon, and Overall) and for each pollinator guild (total visits, honeybee, bumblebee, solitary, butterfly). Each correlation reports the coefficient (`Spearman_r`), raw `p_value`, sample size `n`, and adjusted significance. A positive `r` indicates a compound that tracks **more** pollinator visits; a negative `r`, **fewer**. To guard against false positives from large-scale multiple testing, p-values are adjusted with the **Benjamini–Hochberg false discovery rate** (`FDR` column; significance flagged at FDR < 0.05); a Bonferroni-corrected value is also computed for reference.

## Data

To keep this a fully public, self-contained demo, the repository ships **synthetic data — invented values, not the real study measurements**. Every file the app loads (`cleaned_voc_pollinator_data.csv`, the precomputed `correlations_*.csv` tables, and the `voc_info.csv` VOC-to-chemical-class lookup) is generated with the **same schema and column names** as the original dataset — the 300+ VOC abundance columns, the pollinator-visit counts, and the `Spearman_r` / `p_value` / `n` / `FDR` / Bonferroni fields — so the app runs live as a complete, browsable simulation of the real analysis. This exposes **no real measurements, no plot coordinates, and no actual research findings**; the genuine field dataset and the raw GC–MS chromatograms are kept private and are not part of this repository.

## Citation & contact

Dr. Efrat Dener, Ben-Gurion University of the Negev (BGU).
ORCID: [0000-0001-5504-0358](https://orcid.org/0000-0001-5504-0358).

If you use this tool or its outputs, please cite the author and link to the live application.
