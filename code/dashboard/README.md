# Results dashboard

An interactive HTML page for browsing the stage 7 results. Built by
`code/R/13_results_dashboard.R` (skill `/results-visualizer`) from the result
files of `04_estimate.R` and `05_robustness.R` in `data/interim/stage7/`.

```
"C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/13_results_dashboard.R real
"C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/13_results_dashboard.R synthetic effect   # or: synthetic null
```

| File | Tracked | Content |
|---|---|---|
| `results-dashboard-template.html` | yes | page layout and drawing code, no data |
| `results-dashboard-real.html` | no (gitignored) | the dashboard with the real results |
| `results-dashboard-synthetic-<effect\|null>.html` | no (gitignored) | the same page on the simulated panels |

Open the rendered file in any browser; it needs no server and no network.
It holds model-level estimates only (no cell-, IJV- or person-level rows, no
ids, no Revelio labels). Share it only on the PI's instruction. For the real
results the script checks the baseline rows against
`manuscript/tables/tab-s7-confirmatory.md` and stops if they differ.

Filters (left): test, estimator, robustness item, interval basis, decisive
term only. Tabs:

- Confirmatory: baseline rows with the decisive p, Holm p and verdict as
  stored in `final.rds`.
- Robustness forest: the chosen test across the robustness set, baseline as
  a diamond.
- Event study: H4a, H4b (i), C1 (a), C1 (b); for H4a also the HonestDiD sets.
- Placebo domains: the H4a coefficient for every domain, REG_B highlighted.
- Unknown-history bounds: H1 and H3 against the bounds (open PI decision at
  gate 7).
- All rows: sortable table for the filters in force.
