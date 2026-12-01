---
name: results-visualizer
description: >
  Use this skill to turn the stage 7 results of the IJV staffing study into an
  interactive HTML dashboard for exploring them: filters by test, robustness
  item, estimator, sample and clustering; forest, event-study, placebo and
  bounds plots; and a sortable table of the model statistics, all in one
  self-contained file that opens in a browser. Triggers: "build a results
  dashboard", "make an interactive visualization", "let me filter the
  results", "visualize the model output", "explore the estimates
  interactively", "show the robustness checks side by side", or any request to
  browse the results beyond the static tables. Not for the manuscript tables
  and figures (`/estimate`, `code/R/04_estimate.R`, `05_robustness.R`).
---

# Results Visualization: An Interactive HTML Dashboard

Customized on 2026-12-01 from the seminar template `3B-results-visualizer.md`
for the IJV staffing study (Floh, Mohr, Thanyi; target JIBS).

## What This Skill Does

Reads the result files that stage 7 writes and produces **one self-contained
HTML file**, with no server and no build step, in which the PI and the
co-authors can browse the results: pick a test, see how its estimate moves
across the robustness set, look at the event study and the placebo domains,
and read the statistics in a sortable table. The generic template ships with
the skill (`templates/results-dashboard-template.html`, copied unchanged from
the seminar folder) and is adapted once for this project.

The template assumes predictions per subgroup of respondents and one
coefficient table. This study has neither. Its results are about 260 rows of
estimates: eight confirmatory tests (H1, H2, H3, H4a, H4b (i) and (ii), C1 (a)
and (b)), each with a baseline row and up to 47 robustness rows, with
intervals under several clustering schemes, plus event-study coefficients,
HonestDiD sets and 96 placebo domains. The subgroup filters therefore select
**specifications**, not people, and the plot types are rewritten for that
(forest across variants, event study, placebo distribution, bounds).

Place in the workflow (`docs/workflow.md`): not a numbered stage and no gate.
It belongs to the `quant-analyst` agent and reads stage 7 outputs; it does not
estimate anything, change a verdict, or approve a gate. The static tables and
figures stay the job of `04_estimate.R` and `05_robustness.R`; the dashboard
reads the same result files, so the two cannot disagree. The companion seminar
skill `3C-results-reporter.md` is not customized for this project.

---

## Customize This Skill (completed)

The **core** block is identical in all ten skills and was copied unchanged
from `.claude/skills/research-ideation/SKILL.md`. The **skill-specific**
block and the **extensions** apply only here.

```yaml
# ---------- CORE — identical in all ten skills ----------
field:                 international business
subfield:              international joint ventures: staffing, control and organizational design
target_venue:          Journal of International Business Studies
citation_style:        APA 7 in text; JIBS reference list (manuscript/csl/journal-of-international-business-studies.csl)
software:              R
replication_standard:  code-only package: scripts in code/R/ reproduce every table and figure from the licensed exports; Orbis, Revelio and BoardEx data are not shareable; pre-analysis plan fixed at gate 5

# ---------- SKILL-SPECIFIC — results-visualizer ----------
outcome_label:         log share of the staffing category (Poisson coefficient), with percent change per SD and percentage points as effect sizes
key_predictor:         the decisive term of each test (column decisive_term; e.g. coord_dependence for H1, cd_host for H3, exposed x post x REG_B for H4a)
subgroup_vars:         test (id), robustness item (item), variant, estimator (pois, frac, lin, linu), clustering (two-way, IJV, dyad, dyad_all)
plot_types:            forest, event, placebo, bounds
stat_columns:          test, variant, estimator, estimate, 95% CI with its clustering basis, decisive p (one-sided), Holm p (confirmatory family only), percent change [95% CI], pp, cells used, IJVs, clusters, same sign as baseline, verdict
palette:               grayscale (as the manuscript figures); color only for an on-screen copy, never as the only code
data_embedding:        inline (the feed is a few hundred aggregated rows; one portable file)

# ---------- EXTENSIONS (three-edit pattern, see the last section) ----------
disclosure_guard:      the feed holds model-level estimates only: no cell-, IJV- or person-level rows, no Revelio role or company labels (placebo domains keep their short codes), no ids; the plan's display rule for sparse cells (leads pooled when fewer than 25 exposed REG cells have a positive denominator) is kept
verdict_source:        verdicts, Holm p-values, the causal-language flag and the pre-trend result are read from data/interim/stage7/final.rds and shock.rds; the dashboard never recomputes or relabels them
sharing:               the rendered file stays local (gitignored); it goes to the co-authors only on the PI's instruction, as a private claude.ai Artifact or by Dropbox; nothing is posted publicly before the PI decides gate 7
```

Notes on four values:

- `key_predictor`: there is no single focal variable. Each test has its own
  decisive term, and the dashboard pivots on the test.
- `stat_columns` has no significance stars. The tables of stage 7
  (`manuscript/tables/tab-s7-*.md`) report estimates with 95 percent
  intervals and exact p-values, and the plan decides by exact one-sided and
  Holm p-values. The dashboard follows the tables. `citation_style` therefore
  changes only the rounding (three decimals for estimates and p, one for
  percent, two for pp, as in `tab-s7-confirmatory.md`).
- `disclosure_guard` exists because the repository is public and the data
  are licensed (`CLAUDE.md` rule 2, `data/README.md`, "Licence reminder").
  Model estimates are what the committed tables already show; the dashboard
  adds nothing below that level.
- `verdict_source` protects `CLAUDE.md` rule 4: H1 to H3 are associations
  across domains inside the IJV-year, and causal wording for H4 is not
  permitted (gate 7 file, S13 pre-trends). Captions and annotations use the
  wording of `reviews/gate-7-results.md`.

Where each value comes from:

| Value | Source in this repository |
|-------|---------------------------|
| Core block | `.claude/skills/research-ideation/SKILL.md` |
| `outcome_label`, `key_predictor`, `stat_columns` | `manuscript/tables/tab-s7-confirmatory.md`, `reviews/gate-7-results.md` |
| `subgroup_vars` | columns of `data/interim/stage7/rob-all.rds` (`id`, `item`, `variant`, `estimator`, and the `*_twoway`, `*_ijv`, `*_dyad`, `*_dyad_all` interval columns) |
| `plot_types` | the stage 7 figures (`fig-s7-robustness-forest`, `-event-study-*`, `-honestdid-h4a`, `-placebo-domains`) and the open PI decision on the bounds (gate 7 file) |
| `palette` | the manuscript figures in `manuscript/figures/` |
| `disclosure_guard` | `CLAUDE.md` rule 2, `data/README.md`, the plan's display rule (`reviews/gate-5-pre-analysis-plan.md`) |
| `verdict_source` | `code/R/04_estimate.R` (step `final`), `CLAUDE.md` rule 4 |
| `sharing` | public repository (`.gitignore`), gate 7 Status PENDING |

### Where your values change the output

| Step | What changes |
|------|--------------|
| Step 1 — Data feed | `data_embedding: inline` embeds the feed as JSON in the HTML; `disclosure_guard` decides which columns and rows may enter it; `subgroup_vars` decides which columns are kept as filter keys |
| Step 2 — Configure | `key_predictor` makes the test the pivot; `outcome_label` and `palette` set titles, axes and markers |
| Step 3 — Plots | `plot_types` replaces the template's bar and interaction builders with forest, event, placebo and bounds |
| Step 4 — Statistics table | `stat_columns` sets the columns; `verdict_source` fills verdict and Holm p from `final.rds`; no stars |
| Step 5 — Package | `replication_standard` and `sharing`: the generator script is committed, the rendered file is not, and sharing waits for the PI |

---

## Inputs (preset; ask the PI only for what is specific to the run)

| Input | Value |
|-------|-------|
| `results_data` | `data/interim/stage7/rob-all.rds` (robustness rows) and the baseline rows `final.rds$b` (same columns) |
| `model_stats` | `final.rds` (`family`, `holm`, `verdict`, `causal_h4a`, `trend_ok_4a`), `static.rds`, `shock.rds` (`es` for H4a and H4b (i), `honest`, `antic`, `lead_cells`, `pool_leads_display`), `c1.rds` (`es` for C1 (a) and (b)), `rob-placebo.rds`, `rob-bands.rds` |
| `world` | `real` (gate 6 is approved, so the real results may be read) or `synthetic` (`data/interim/stage7-synthetic-<effect|null>/`, for testing the dashboard against planted effects) |
| `annotations` | Optional; the PI names them. Default: the verdict line of each test, as worded in the gate 7 file |

Read `CLAUDE.md` (rules 2, 4 and 5), `reviews/gate-7-results.md` and the
column list of `rob-all.rds` before Step 1. Re-read the gate 7 file before
quoting any number: results change when a PI decision changes a rule (for
example the Capital IQ listing rule, still a proposal on 2026-12-01).

---

## Step-by-Step Protocol

### Step 1 — Prepare the Data Feed

One R script writes the feed and the HTML: `code/R/13_results_dashboard.R`
(next free number in `code/R/`), run as

```
"C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/13_results_dashboard.R [real|synthetic effect|synthetic null]
```

It sources `code/R/00_setup.R`, needs `data.table` and `jsonlite` (both load
on the PI's computer on 2026-12-01), and builds five tables:

```r
source("code/R/00_setup.R"); require_pkgs(c("data.table", "jsonlite"))
d   <- file.path(paths$interim, "stage7")                       # synthetic: stage7-synthetic-<world>
fin <- readRDS(file.path(d, "final.rds")); sh <- readRDS(file.path(d, "shock.rds"))
rob <- readRDS(file.path(d, "rob-all.rds")); pl <- readRDS(file.path(d, "rob-placebo.rds"))
base <- rbindlist(fin$b, fill = TRUE)                           # one baseline row per test
res  <- rbindlist(list(base, rob), fill = TRUE)
# results: one row per test x variant x estimator, intervals long by clustering basis
keep <- c("id", "item", "variant", "estimator", "decisive_term", "estimate", "pct", "pct_low", "pct_high",
          "pp", "pp_low", "pp_high", "cells_used", "ijvs", "clusters_dyad", "p_main", "p_boot_pos", "same_sign", "note")
ci <- rbindlist(lapply(c("twoway", "ijv", "dyad", "dyad_all"), function(b) {
  cols <- paste0(c("estimate_", "ci_low_", "ci_high_", "p1_"), b)
  if (!all(cols %in% names(res))) return(NULL)
  res[, c("id", "variant", "estimator", cols), with = FALSE][, basis := b][]
}), use.names = FALSE)
# family: test, one-sided p, Holm p, verdict, straight from final.rds
fam <- cbind(fin$family, verdict = fin$verdict)
# events: pooled leads when the display rule says so, never the separate sparse years
c1  <- readRDS(file.path(d, "c1.rds"))                         # C1 (a) and (b) event studies live here
es  <- c(sh$es, c1$es)                                          # H4a, H4bi, C1a, C1b
ev  <- rbindlist(lapply(names(es), function(t) {
  x <- if (isTRUE(sh$pool_leads_display)) es[[t]]$coef_pool else es[[t]]$coef_sep; copy(x)[, test := t][] }), fill = TRUE)
# placebo: domains are SOC minor-group codes (public) and REG_B; any other key stops the run
plc <- copy(pl$res)[order(-estimate)]
stopifnot(all(grepl("^[0-9]{2}-[0-9]$|^REG", plc$domain)))
meta <- list(world = WORLD, built = format(Sys.time(), "%Y-%m-%d %H:%M"), plan = "pap-v1.1",
             commit = system("git rev-parse --short HEAD", intern = TRUE),
             gate7 = sub("^Status: ", "", grep("^Status:", readLines("reviews/gate-7-results.md"), value = TRUE)[1]),
             causal_h4 = fin$causal_h4a)
```

Rules for the feed:

- **Generated, never typed.** Every number comes from the `.rds` files that
  also feed `tab-s7-*`. Column names are taken from the files; if a column
  in the code above is missing, read the names (`names(rob)`) and adapt,
  do not invent a value.
- **`disclosure_guard`.** Drop every column that is not in the list above
  before writing JSON. Nothing at the cell, IJV, parent or person level enters
  the feed. Placebo domains are SOC minor-group codes (public) and REG_B; the
  script stops if a key has any other form, because it could be a Revelio
  role or company name. The sparse-lead display rule is applied in R, not
  in the browser.
- **`data_embedding: inline`.** The template holds its demo data in one
  object, `const DASH_DATA = {"feed": [...], "stats": [...]}`, from which
  `FEED` and `STATS` are taken. Replace that one line with the project feed,
  written by `jsonlite::toJSON(list(feed = ..., stats = ..., events = ...,
  placebo = ..., family = ..., meta = ...), dataframe = "rows", digits = NA,
  na = "null", auto_unbox = TRUE)`.

### Step 2 — Configure the Dashboard

Copy `templates/results-dashboard-template.html` to
`code/dashboard/results-dashboard-template.html` once (committed), and let
the script fill it. The `CONFIG` block for this project:

```js
const CONFIG = {
  title:        "IJV staffing: stage 7 results",
  subtitle:     "",                                  // filled from META: world, plan tag, commit, build time, gate 7 status
  outcomeLabel: "Poisson coefficient (log share)",   // outcome_label; forest x-axis
  keyPredictor: "id",                                // the test is the pivot
  predictorOrder: ["H1","H2","H3","H4a","H4b (i)","H4b (ii)","C1 (a)","C1 (b)"],
  subgroupVars: ["item","estimator","basis"],        // filters within the chosen test
  statColumns:  ["id","variant","estimator","estimate","ci","basis","p_main","holm","pct","pp","cells_used","ijvs","clusters_dyad","same_sign","verdict"],
  palette:      "grayscale",
  plotTypes:    ["forest","event","placebo","bounds"],
  citationStyle:"APA 7",                             // rounding only; stars switched off (see below)
  annotations:  []                                   // default: verdict line per test from FAMILY
};
```

Two template behaviors are switched off: `stars()` returns an empty string
for every style, and the table note states "Estimates with 95 percent
confidence intervals; p-values one-sided as in the pre-analysis plan; Holm
correction over the six family members; no significance stars." The
subtitle always shows the world (`real` or `synthetic`) so a synthetic
dashboard can never be mistaken for results.

### Step 3 — Plots

The template's `bar` and `interaction` builders are removed. The charts are
drawn as inline SVG by a small function in the page, not with Chart.js as in
the template: the preview pane and an offline reader cannot load a library
from a CDN, and a file that needs the network fails the first quality check
(found on 2026-12-01).

- `forest` — for the chosen test, one row per variant: point estimate and
  95 percent interval in the chosen clustering basis, the baseline marked by
  a filled diamond and a vertical reference line, zero as a solid line, rows
  ordered by robustness item number. Hover shows the variant text, the cells
  and clusters used, and the note. Filters: item, estimator, basis.
- `event` — for H4a, H4b (i), C1 (a) and C1 (b): coefficients by year with
  intervals, reference year and onset marked, leads pooled where the display
  rule says so, the HonestDiD set at M-bar = 1 as a band for H4a. The caption
  states the pre-trend result and that causal language is not permitted when
  `META.causal_h4` is false.
- `placebo` — the 96 domain estimates as a sorted strip, REG_B highlighted by
  shape and label, with its rank (`reg_rank`) in the caption.
- `bounds` — for H1 and H3: baseline against the bounds for unknown
  histories (entrant windows 1 and 5 years), so the sign flip under the
  independent bound is visible. Labeled "open PI decision on presentation"
  until the PI decides it at gate 7.

Every plot has a title, axis labels and a legend; groups differ by marker
shape or line dash as well as gray value.

### Step 4 — Statistics Table

The `stats` tab lists the feed rows for the filters in force, sortable by
column, with a search box over the variant text. The verdict and Holm p are
joined from `FAMILY` for the baseline rows only; robustness rows show "same
sign as baseline" and never a verdict, because the plan does not let a
robustness result change one. The "copy as manuscript table" button stays,
but its output is for checking against `tab-s7-*`, not for pasting into the
manuscript: manuscript tables are written by script (`CLAUDE.md` rule 5).

### Step 5 — Package

```
code/R/13_results_dashboard.R                    # committed: builds feed and HTML
code/dashboard/results-dashboard-template.html   # committed: the adapted template, no data
code/dashboard/README.md                         # committed: what it shows, how to build and open it
code/dashboard/results-dashboard-<world>.html    # gitignored: the rendered dashboard with data
```

Add `code/dashboard/results-dashboard-*.html` to `.gitignore` next to the
Quarto build lines, and add the script to the run-order table in `README.md`
after `05_robustness.R`. The README in `code/dashboard/` states the script,
the result files it reads, the plan tag, and one line per filter and plot.
`sharing`: when the PI asks to show the dashboard to the co-authors, publish
the rendered file as a private claude.ai Artifact (or put it in the project
Dropbox) and give the PI the link; it is not posted on GitHub or OSF.

---

## Quality Checks

- [ ] The dashboard opens offline in a plain browser, with no server and no build step
- [ ] Every filter maps to a real column of the feed and re-filters both the plots and the table
- [ ] The baseline estimate, interval, p and Holm p of every test match `tab-s7-confirmatory.md` to the last printed digit; three robustness rows picked at random match `tab-s7-robustness-*.md`
- [ ] `stat_columns`: all columns present, rounding as in the stage 7 tables, no significance stars
- [ ] `disclosure_guard`: the feed holds no cell-, IJV- or person-level row, no id and no Revelio label; placebo domains carry short codes only; sparse leads are pooled as the plan's display rule requires
- [ ] `verdict_source`: verdicts and Holm p come from `final.rds`; no robustness row carries a verdict; no caption uses causal wording for H1 to H3, or for H4 while `causal_h4a` is false
- [ ] The subtitle shows the world, plan tag, commit and build time; a synthetic dashboard says so on every view
- [ ] Plots have titles, axis labels and legends; nothing is coded by gray value or color alone
- [ ] `sharing`: the rendered HTML is gitignored and was not shared beyond the PI without the PI's instruction
- [ ] The feed was generated by `code/R/13_results_dashboard.R` from the result files and rebuilds with one command

---

## Common Failure Modes to Avoid

- **Treating a robustness row as a verdict.** A robustness interval that excludes zero does not upgrade "no support" (the gate 7 file explains this for 13b and H2).
- **Mixing clustering bases in one view.** The H1 to H3 decisive intervals are two-way; H4 and C1 are dyad-clustered. The forest shows one basis at a time and names it.
- **Showing sparse leads year by year.** The plan pools them when fewer than 25 exposed REG cells exist; the dashboard follows the plan.
- **Shipping role labels.** The feed carries codes and variant descriptions, never a Revelio role or company name; check each new column before it enters the feed.
- **Typing a number into the HTML.** If a value is wrong, fix the script or the result file, then rebuild.

---

## Extending the Template (Exercise 3B Part 2)

Adding a field takes three edits, and all three matter:

1. Add the key to the **skill-specific block**.
2. Add a row to **Where your values change the output**, naming the step it affects.
3. Add a line to **Quality Checks**, so the new behavior is verified, not assumed.

Three fields were added this way on 2026-12-01: `disclosure_guard` (Step 1),
`verdict_source` (Steps 3 and 4) and `sharing` (Step 5). They have not been
tested yet. Test each twice, once set and once as a placeholder; if the
output is the same, the skill is ignoring the field.

Further candidates: `compare_worlds` (switch the feed between the real
results and the synthetic effect and null worlds, to show what recovery
looked like); `stake_bands` (a fifth plot from `rob-bands.rds`, part C of
the plan); `download_png` (per-chart export, but manuscript figures stay
script-written, so only for slides); `cross_filter` (clicking a forest row
filters the table to that variant).
