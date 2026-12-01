---
name: results-reporter
description: >
  Use this skill to turn the stage 7 results of the IJV staffing study into
  journal-ready output for JIBS: manuscript and appendix tables, figures, the
  results fact sheet that the Results section is written from, the comparison
  of results with the pre-analysis plan, and the code-only replication
  package. Triggers: "make a results table", "format the regression output",
  "create a figure", "prepare the results section", "compare the results with
  the pre-analysis plan", "build the online appendix", "build a replication
  package", or any request to turn statistical output into publication-ready
  content. The prose of the Results section is written by `/write-section
  results`; the estimation itself is `/estimate`.
---

# Results Reporting: Tables, Figures, Fact Sheet & Replication Package

Customized on 2026-12-01 from the seminar template `3C-results-reporter.md`
for the IJV staffing study (Floh, Mohr, Thanyi; target JIBS).

## What This Skill Does

Takes the stage 7 results and produces what the manuscript and the
submission need from them: the tables and figures in their final form, a
results fact sheet per hypothesis (the numbers and the verdict, with the file
each number comes from), the comparison of the results with the pre-analysis
plan, the online appendix, and the replication README.

The template pastes model output into hand-built tables, builds mediation
tables and moderation plots, writes the Results prose from a fill-in text,
and assumes data can be shared. None of that fits here. The study has no
mediation and no moderation plot; its tables and figures are already written
by `code/R/04_estimate.R` and `05_robustness.R`, and `CLAUDE.md` rule 5
forbids typing a number into a table. So this skill **specifies and checks**
the script-written output instead of building it by hand, adds what the
scripts do not yet do (numbering, Word output, appendix assembly), and hands
the Results prose to the `academic-writer` agent with a fact sheet, because
prose follows the `academic-writing` skill (rule 3).

Place in the workflow (`docs/workflow.md`): not a numbered stage and no gate.
The table and figure work belongs to the `quant-analyst` agent (stage 7
outputs, gate 7); the fact sheet feeds stage 8 (`/write-section results`,
gate 8); the replication package is checked at stage 10 (gate 10). It never
changes a verdict, a gate status or the plan.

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

# ---------- SKILL-SPECIFIC — results-reporter ----------
table_style:           JIBS: self-contained tables with notes on estimator, fixed effects, clustering, sample and cell threshold; estimates with 95 percent confidence intervals and exact p-values, no significance stars (as the stage 7 tables); effect sizes in percent and percentage points
figure_format:         pdf (vector, for submission) and png (for Word and previews), both written by script
osf_preregistration:   true in substance: the pre-analysis plan is tagged in Git (pap-v1.0, pap-v1.1); a public registration (OSF or other) is not decided
supplementary:         true: online appendix with the robustness set, placebo domains, HonestDiD, stake bands, the samples table and the deviations table

# ---------- EXTENSIONS (three-edit pattern, see the last section) ----------
claim_calibration:     H1 to H3 are reported as associations between domains inside the IJV-year; H4 and C1 get causal wording only if the plan's two conditions hold (pre-trend rule and HonestDiD at M-bar = 1 excluding zero), which on 2026-12-01 they do not; a robustness result never changes a verdict
table_numbering:       script names tab-s7-<name> and fig-s7-<name> now; manuscript numbers (Table 1, Figure 1, Table A1) are assigned in one mapping file once the PI fixes the order; the proposed file rule tbl<n>-/fig<n>- still waits for the PI
word_route:            Word output through Quarto: the manuscript includes the .md tables and the .png figures, and quarto render manuscript/manuscript.qmd writes the .docx with the JIBS CSL; flextable is not needed for that route
```

Notes on four values:

- `table_style`: no stars because the plan decides by exact one-sided and
  Holm p-values and the stage 7 tables print intervals and exact p. Whether
  JIBS asks for anything else in tables is a point to verify against the live
  author guidelines (`docs/jibs-guidelines-notes.md`, items marked "verify").
- `osf_preregistration`: the template's "observed against predicted" section
  is required here in full, because the plan is binding (`CLAUDE.md`, gate 5)
  and gate 7 lists 14 departures for the PI. Write it even where the
  comparison is unflattering (H2, H4, C1).
- `claim_calibration` carries `CLAUDE.md` rule 4 into every caption, note and
  fact sheet line. The flag is read from `final.rds` (`causal_h4a`), never set
  by hand.
- `word_route`: gate 7 asks whether the PI wants `.docx` tables from R
  (needs `flextable` or the R package `pandoc`, neither installed). The
  Quarto route gives Word tables without either; the open decision is
  whether separate `.docx` table files are still wanted.

Where each value comes from:

| Value | Source in this repository |
|-------|---------------------------|
| Core block | `.claude/skills/research-ideation/SKILL.md` |
| `table_style` | `manuscript/tables/tab-s7-confirmatory.md` (notes), `docs/jibs-guidelines-notes.md` |
| `figure_format` | `manuscript/figures/fig-s7-*.{pdf,png}` |
| `osf_preregistration` | tags `pap-v1.0`, `pap-v1.1`; `.claude/skills/statistical-analyst/SKILL.md` (`preregistered`) |
| `supplementary` | `manuscript/tables/tab-s7-robustness-*`, `-placebo-domains`, `-honestdid`, `-stake-bands`, `-samples` |
| `claim_calibration` | `CLAUDE.md` rule 4, `reviews/gate-7-results.md` (S13 pre-trends) |
| `table_numbering` | `.claude/skills/research-organizer/SKILL.md` (Step 2, Output) |
| `word_route` | `manuscript/_quarto.yml`, `manuscript/manuscript.qmd`, gate 7 decision on Word tables |

### Where your values change the output

| Step | What changes |
|------|--------------|
| Step 1 — Tables | `table_style` sets the columns, notes and rounding; `table_numbering` maps script names to manuscript numbers |
| Step 2 — Figures | `figure_format` sets the export pair; `claim_calibration` sets the caption wording |
| Step 3 — Fact sheet and plan comparison | `osf_preregistration` adds the observed-against-planned table and the deviations table; `claim_calibration` sets the verdict wording |
| Step 4 — Online appendix | `supplementary` decides which tables and figures move to the appendix |
| Step 5 — Word output | `word_route` decides how tables reach Word |
| Step 6 — Replication package | `replication_standard`: code only, data access described, nothing licensed included |

---

## Inputs (preset; ask the PI only for what is specific to the run)

| Input | Value |
|-------|-------|
| `model_output` | `data/interim/stage7/*.rds` (gitignored) and the script-written tables in `manuscript/tables/tab-s7-*.md` and `.tex` |
| `hypotheses` | `reviews/gate-5-pre-analysis-plan.md` (tag `pap-v1.0`) with the amendments of `pap-v1.1` in `docs/decisions.md` |
| `verdicts` | `reviews/gate-7-results.md`, which copies them from `final.rds`; final only when the PI decides gate 7 |
| `table_format` | JIBS (see `table_style`) |
| `figures_needed` | the eight `fig-s7-*` figures; which go into the paper and which into the appendix is the PI's choice (Step 4) |
| `journal_target` | JIBS; guideline items marked "verify" in `docs/jibs-guidelines-notes.md` are checked by the PI or the reference-manager agent |

Read `CLAUDE.md` (rules 1, 3, 4 and 5), `reviews/gate-7-results.md` and the
notes of `tab-s7-confirmatory.md` before Step 1. Re-read the gate 7 file
before quoting a number: a PI decision at gate 7 (the Capital IQ listing rule,
the departures, the presentation of the bounds) can change what is reported.

---

## Step-by-Step Protocol

### Step 1 — Tables

The tables exist; this step checks them and maps them to the manuscript.

1. **Inventory.** List the `tab-s7-*` files with their title line and note.
   The current set: `confirmatory`, `samples`, `core-checks`, `pretrend`,
   `event-study`, `honestdid`, `secondary`, `h1-levels-exploratory`,
   `robustness-static`, `robustness-shock`, `robustness-c1`,
   `placebo-domains`, `stake-bands`.
2. **Check each table against `table_style`.** Every note names the estimator,
   the fixed effects, the clustering, the sample and the cell threshold; every
   estimate carries a 95 percent interval; p-values are exact and say whether
   they are one- or two-sided and which test (permutation, score bootstrap,
   clustered); effect sizes are in percent and percentage points against the
   reference share; there are no stars. Exploratory and secondary results are
   labeled as such and kept apart from the confirmatory family.
3. **A fix goes into the script.** If a table needs a change (a column, a
   note, a label), change the writer in `code/R/functions/estimation.R` or
   the step in `04_estimate.R` / `05_robustness.R`, rerun that step, and
   diff the new table against the old. Never edit a `tab-s7-*` file by hand.
   Changes to stage 7 outputs after gate 7 is decided are proposed in the gate
   file first (`CLAUDE.md` rule 7).
4. **Numbering (`table_numbering`).** Once the PI fixes the order, write
   `manuscript/tables/numbering.md`: one row per manuscript number (Table 1,
   Table 2, Table A1 ...) with the script file it shows. The manuscript refers
   to tables only through this mapping; the script names stay as they are.
5. **Descriptives.** The manuscript needs a descriptive table (sample by
   source, host region, years; staffing shares by category). If no script
   writes one, propose it for `04_estimate.R` (a new step) and mark the place
   in the fact sheet with `[DATA: descriptive table by script]`; never fill
   it from the panel by hand.

### Step 2 — Figures

The eight `fig-s7-*` figures exist as `.pdf` and `.png`. Check that each has
axis labels, a legend where there is more than one series, a reference line
at zero for coefficient plots, the reference period marked in the event
studies, and no meaning carried by color alone. Captions are written by the
`academic-writer` from the fact sheet and follow `claim_calibration`: the
event-study figures for H4 and C1 say that the pre-trend tests pass with
little power and do not license a causal reading. JIBS figure dimensions and
resolution are a "verify" item; until checked, keep the vector `.pdf` as the
submission file. A figure change, like a table change, goes into the script.

### Step 3 — Results Fact Sheet and Comparison With the Plan

Write `manuscript/results-facts.md` (tracked; aggregated results only). It is
the only source the Results section draws numbers from, and every number in
it names its file.

For each test of the confirmatory family (H1, H2, H3, H4a, H4b, C1), one block
in this form:

```
H3 (pre-analysis plan pap-v1.1, part B)
Prediction:   among local hires in IJVs with a host-country parent, the parent-origin share rises with coord_dependence
Criterion:    cd_host slope > 0; decisive test: permutation over domains, one-sided; Holm over six members at 0.05
Estimate:     0.187 [0.129, 0.245], two-way (IJV, domain)            source: tab-s7-confirmatory.md
Effect size:  +20.5% [13.7, 27.8] per SD; +1.27 pp at a reference share of 0.062   source: tab-s7-confirmatory.md
Decisive p:   0.002 (one-sided); Holm p 0.012                        source: tab-s7-confirmatory.md
Core checks:  all hold                                                source: tab-s7-core-checks.md
Verdict:      support (association across domains within the IJV-year; not causal)   source: final.rds via gate 7
Robustness:   signs hold in k of n rows; the rows that differ, by item  source: tab-s7-robustness-static.md
Open at gate 7: [name the PI decision that could change this block, or "none"]
```

The numbers above are copied from `tab-s7-confirmatory.md` as of 2026-12-01
to show the form; rebuild every block from the tables, do not copy them from
here.

Then two tables, both required by `osf_preregistration`:

- **Observed against planned.** One row per test: the prediction, the
  criterion, the result, the verdict. Unsupported predictions are stated as
  plainly as supported ones; a result in the opposite direction (H4b (i),
  C1 (a)) is named as such, with the plan's rule for "evidence against".
- **Deviations from the plan.** One row per departure listed in the gate 7
  file, with its date in `docs/decisions.md`, the reason, whether it was forced
  or chosen, and whether the result is reported as planned, exploratory or
  secondary. Until the PI accepts the departures at gate 7, the table is
  marked "proposed".

`claim_calibration` applies to every line: "is associated with" for H1 to H3,
no "effect of", "leads to" or "causes" for H4 and C1 while `causal_h4a` is
false, and no upgrade of a verdict from a robustness row. The fact sheet uses
the verdict labels of the plan (support, partial support, no support), not
"significant".

### Step 4 — Online Appendix (`supplementary`)

Propose the split between paper and appendix to the PI; the PI decides. A
default to propose: in the paper the confirmatory table, the samples table and
the H4a event-study figure; in the appendix the core checks, pre-trends,
event-study coefficients, HonestDiD, secondary and exploratory results, the
three robustness tables, the placebo domains, the stake bands, the bounds for
unknown histories, and the deviations table. Assemble the appendix as
`manuscript/appendix.qmd` that includes the same script-written files, so the
paper and the appendix cannot diverge. Appendix tables are numbered A1, A2 ...
through the mapping of Step 1.

### Step 5 — Word Output (`word_route`)

The manuscript is Quarto (`manuscript/manuscript.qmd`, format `docx` in
`manuscript/_quarto.yml`). Tables enter the sections as includes of the `.md`
files (`{{< include ../tables/tab-s7-confirmatory.md >}}`) and figures as
`![caption](../figures/fig-s7-event-study-h4a.png)`; `quarto render
manuscript/manuscript.qmd` writes the Word file with the JIBS CSL. Rendered
`.docx` and `.pdf` files are gitignored. Final Word polishing and tracked
changes use the `docx` skill. If the PI still wants separate `.docx` table
files at gate 7, offer to install `flextable` into the user library, wait for
the PI's approval, and add it to the package list in `README.md`.

### Step 6 — Replication Package (`replication_standard`)

No data are distributed. The package is the repository at a tagged commit plus
a replication README, `REPLICATION.md` in the repository root, drafted at
stage 10 for gate 10:

```markdown
# Replication: [manuscript title]

## What this reproduces
Every table and figure of the manuscript and the online appendix, from the licensed exports.

## Data access
Orbis, Capital IQ, Revelio Labs and BoardEx through WRDS, with the reader's own subscription.
No data are included. Extraction scripts: code/R/wrds/ (run order in README.md); each logs pooled counts.
The manager interviews are not shareable (consent terms).

## Software
R 4.6.1; packages with versions: [from sessionInfo() of the final run, or renv.lock if the PI adopts renv]
Quarto [version] for the manuscript and the analysis report.

## Run order
1. WRDS extraction: code/R/wrds/ in the order of README.md
2. Panel: code/R/02_build_panel.R, code/R/03_measures.R (and the robustness samples)
3. Estimation: code/R/04_estimate.R real, code/R/05_robustness.R real
4. Manuscript: quarto render manuscript/manuscript.qmd

## Pre-analysis plan
reviews/gate-5-pre-analysis-plan.md at tag pap-v1.0; amendments at tag pap-v1.1 (docs/decisions.md).

## Seeds
set.seed(20261125) before every permutation and bootstrap (code/R/04_estimate.R, plan B0.5).

## Simulated check
code/R/tests/synthetic_stage7_panels.R and the recovery reports in data/synthetic/stage7-synthetic-2026-12-01/.
```

Package versions come from a `sessionInfo()` written by the final run, not
from memory. A contact line is added only if the PI supplies one for this
purpose. Whether the code is also deposited elsewhere (OSF, a journal
archive) is not decided; ask the PI before the README promises it.

---

## Quality Checks

- [ ] Every reported estimate carries a 95 percent interval, an exact p-value with its sidedness and test, and an effect size in percent and percentage points
- [ ] `table_style`: table notes name estimator, fixed effects, clustering, sample and cell threshold; no stars; exploratory and secondary results labeled
- [ ] No table, figure or fact sheet number was typed by hand; every number in `results-facts.md` names its source file, and a table or figure change was made in the script and rerun
- [ ] `table_numbering`: manuscript numbers come from `manuscript/tables/numbering.md`; script file names were not changed
- [ ] `figure_format`: each figure exists as `.pdf` and `.png`; axis labels, legend, zero line and reference period present; nothing coded by color alone
- [ ] `osf_preregistration`: the observed-against-planned table and the deviations table exist, cover every test and every departure in the gate 7 file, and mark unaccepted departures as proposed
- [ ] `claim_calibration`: no causal wording for H1 to H3; none for H4 or C1 while `causal_h4a` is false; no verdict changed by a robustness result; verdict labels as in the plan
- [ ] `supplementary`: the appendix includes the same script-written files as the paper; the split was decided by the PI
- [ ] `word_route`: the Word file renders from `manuscript/manuscript.qmd`; rendered files are not committed
- [ ] `replication_standard`: the replication README contains no licensed data, lists package versions from `sessionInfo()`, and the run order matches `README.md`

---

## Common Failure Modes to Avoid

- **Hand-polished tables.** A number fixed in the `.md` file disagrees with the script on the next run and with the dashboard (`/results-visualizer`) at once.
- **"Significant" as a verdict.** The plan decides by its criteria and the Holm correction; a two-way clustered interval that excludes zero is not the decisive test.
- **Robustness as rescue.** H2 under `core` and H4b (i) under dyad clustering have intervals that exclude zero; neither changes a verdict, and the fact sheet says why.
- **Burying the departures.** Every departure from the plan appears in the deviations table, also the ones that look harmless.
- **Promising data.** The replication README describes access; it never links or attaches licensed data.

---

## Extending the Template (Exercise 3C Part 2)

Adding a field takes three edits, and all three matter:

1. Add the key to the **skill-specific block**.
2. Add a row to **Where your values change the output**, naming the step it affects.
3. Add a line to **Quality Checks**, so the new behavior is verified, not assumed.

Three fields were added this way on 2026-12-01: `claim_calibration`
(Steps 2 and 3), `table_numbering` (Step 1) and `word_route` (Step 5). They
have not been tested yet. Test each twice, once set and once as a
placeholder; if the output is the same, the skill is ignoring the field.

Further candidates: `seed` (already fixed by the plan, 20261125; a field
would only matter if a second seed were introduced); `color_blind_safe`
(the figures are grayscale; a field would matter only if color is added);
`renv_lock` (pin package versions for the replication package; no lockfile
exists, the PI decides).
