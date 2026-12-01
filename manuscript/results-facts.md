# Results fact sheet

Built on 2026-12-01 by `/results-reporter`, step 3, after gate 7 was approved
with changes. This is the only source the Method and Results sections draw
numbers from: every number names its file. Aggregated results only; no IJV,
person or Revelio label. Numbers were copied from the script-written tables in
`manuscript/tables/` and from the gate 6 and gate 7 files. If a table is
rebuilt, rebuild the affected lines here from the table.

Claim calibration (`CLAUDE.md` rule 4; gate 7): H1 to H3 are associations
between domains inside the same IJV-year. For H4 and C1, `causal_h4a` is
`FALSE` in `data/interim/stage7/final.rds`: the pre-trend rule passes, but the
HonestDiD set at M-bar = 1 includes zero, so no causal wording ("effect of",
"led to", "caused") is used. Gate 7, decision 4: the support for H1 and H3 is
stated as conditional on how unobserved histories are treated, wherever it is
stated. A robustness row never changes a verdict. Verdict labels are the
plan's (support, partial support, no support).

Reporting rules from the JIBS guidelines (checked 2026-12-01,
`docs/jibs-guidelines-notes.md`): exact p-values, not thresholds; effect sizes
discussed explicitly; leading zeros (0.3, not .3); numbers below 10 written out
in prose.

## Sample and data

| Fact | Value | Source |
|---|---|---|
| Analysis frame | `core_main`, 7,460 IJVs | `reviews/gate-5-pre-analysis-plan.md`, A4 |
| IJVs with at least one parent in Revelio (H1, H3, H4 subset) | 5,882 | gate 5, A4 (from gate 4) |
| Hires 2010 to 2025, all | 3,022,586 | `reviews/gate-6-panel.md`, line 92 |
| Hires with no observed history (no prior position in the three-year window) | 25.9 percent (entrants 11.3, unknown 14.7) | gate 6, line 92 |
| Hiring shares of all 2010-2025 hires | local parent-origin 0.92; international parent-origin 0.37; parent-origin without location 0.02; independent local 52.4; independent international 19.5; independent without location 0.88 (percent) | gate 6, line 92 |
| Prior employer unmapped (counted as independent) | 18.7 percent of hires with an observed history | gate 6, line 170 |
| Main-period hires without a domain | 2.63 percent | gate 6, line 204 |
| Domains | 98 (97 SOC minor groups and REG); REG_B with 22 broad-list codes in the H4 models | `tab-s7-confirmatory.md`, note |
| Cell rule | at least 5 employees on 30 June; hire years 2010 to 2025; positive denominator | `tab-s7-confirmatory.md`, note |

Estimation samples (cells used; IJVs; IJV-years; mean share; within IJV-year
variance share), source `tab-s7-samples.md`:

| Test | Cells used | IJVs | IJV-years | Mean share | Within IJV-year variance share |
|---|---|---|---|---|---|
| H1 | 68,418 | 1,262 | 6,003 | 0.059 | 0.711 |
| H2 | 300,887 | 4,666 | 38,242 | 0.724 | 0.447 |
| H3 | 51,193 | 1,016 | 4,655 | 0.062 | 0.699 |
| H4a | 69,054 | 1,293 | 10,861 | 0.621 | |
| H4b (i) | 59,211 | 1,133 | 9,478 | 0.633 | |
| C1 (a) | 51,638 | 2,581 | 25,468 | 0.639 | |
| C1 (b) | 3,246 | 206 | 2,111 | 0.029 | |

H1 and H3 keep 68,418 of 402,882 and 51,193 of 402,882 given cells, because
IJV-years without any parent-origin hire carry no information under the
Poisson fixed effects (`tab-s7-samples.md`: 196,271 and 178,492 cells removed;
138,193 and 173,197 with a zero denominator).

Exposure (S13), source `tab-s7-samples.md`: H4a 155 exposed IJVs in 23 dyads,
of which 25 IJVs in 11 pairs have REG_B cells in both periods; H4b (i) 114 in
20 dyads (15 in 8 pairs); C1 (a) 294 exposed IJVs in 26 dyads.

## Descriptives: unobserved histories by domain

Source `tab-s7-unknown-history-coord.md` (script `code/R/14_unknown_history_domain.R`;
all main-period hires in the domain panel, 2,943,163 hires, no cell rule):

| Quintile of the domains | Not observed (%), by coordination dependence | Not observed (%), by local embeddedness |
|---|---|---|
| 1 (lowest) | 29.5 | 35.5 |
| 2 | 29.8 | 26.1 |
| 3 | 27.4 | 27.7 |
| 4 | 25.2 | 24.9 |
| 5 (highest) | 21.0 | 22.0 |
| All domains | 25.8 | 25.8 |

Hire-weighted correlation across domains of the not-observed share with
coordination dependence -0.33, with local embeddedness -0.41
(`tab-s7-unknown-history-coord.md`, note). The full domain list is
`tab-s7-unknown-history-domain.md` (supplement). The pooled 25.8 percent
differs from the 25.9 percent above because hires without a domain are not in
the domain panel.

## Confirmatory family (Holm over six members at 0.05)

All estimates are Poisson coefficients (change in the log expected share)
with 95 percent intervals. Source for every line unless noted:
`tab-s7-confirmatory.md`.

```
H1 (organizational origin)
Prediction:   the parent-origin share among hires with an observed history rises with coord_dependence
Criterion:    coord_dependence slope > 0; decisive test: permutation over domains (999), one-sided
Estimate:     0.226 [0.170, 0.282], two-way (IJV, domain); IJV-clustered [0.189, 0.262]
Effect size:  +25.3% [18.5, 32.5] per occupation SD; +23.6% per domain IQR; +1.49 pp [1.09, 1.91] at a reference share of 0.059
Decisive p:   0.003 (one-sided); Holm p 0.015
Core checks:  all hold (fractional logit 0.284, linear weighted 0.005, unweighted 0.006, without imputed scores 0.234, 5-hires rule 0.209)   source: tab-s7-core-checks.md
Verdict:      support (association across domains within the IJV-year; conditional on the treatment of unobserved histories, see Bounds)
Robustness:   sign kept in 36 of 39 variants   source: reviews/gate-7-results.md
```

```
H2 (geographic origin)
Prediction:   the local share among geographically classified hires rises with local_embeddedness
Criterion:    local_embeddedness slope > 0; permutation over domains, one-sided
Estimate:     0.008 [-0.007, 0.024], two-way; IJV-clustered [-0.002, 0.019]
Effect size:  +0.8% [-0.7, 2.4] per SD; +0.8% per IQR; +0.61 pp [-0.50, 1.75] at 0.724
Decisive p:   0.136 (one-sided); Holm p 0.544
Core checks:  signs hold   source: tab-s7-core-checks.md
Verdict:      no support
Robustness:   sign kept in 26 of 28 variants   source: gate 7. In core (robustness 13b) the two-way interval excludes zero, 0.017 [0.001, 0.033]; under the plan this cannot raise the verdict   source: gate 7
```

```
H3 (channel of localization; anchor)
Prediction:   among local hires in IJVs with a host-country parent, the parent-origin share rises with coord_dependence
Criterion:    cd_host slope > 0; permutation over domains, one-sided
Estimate:     0.187 [0.129, 0.245], two-way; IJV-clustered [0.140, 0.234]
Effect size:  +20.5% [13.7, 27.8] per SD; +19.2% per IQR; +1.27 pp [0.85, 1.72] at 0.062
Decisive p:   0.002 (one-sided); Holm p 0.012
Core checks:  all hold (fractional logit 0.240, linear 0.004, without imputed scores 0.191, 5-hires rule 0.174)   source: tab-s7-core-checks.md
Verdict:      support (association; conditional on the treatment of unobserved histories, see Bounds)
Boundary:     not borne out. Slope without a host-country parent 0.168 [0.080, 0.256]; difference -0.019 [-0.108, 0.071], score bootstrap by IJV p 0.363 (one-sided); 107 no-host IJVs with a positive outcome   source: tab-s7-secondary.md
Robustness:   sign kept in 34 of 37 variants   source: gate 7
```

```
H4a (Brexit; geographic part)
Prediction:   in exposed IJVs from 2021, the local share rises more in REG_B than in other domains
Criterion:    exposed x post x REG_B > 0; cluster score bootstrap by dyad (9,999), one-sided
Estimate:     0.006 [-0.133, 0.145], dyad-clustered
Effect size:  +0.6% [-12.4, 15.6]; +0.36 pp [-7.28, 9.15] at the exposed REG_B 2010-2015 share of 0.585
Decisive p:   0.466 (one-sided); Holm p 1.000
Core checks:  all hold (narrow REG list 0.073 [-0.209, 0.355])   source: tab-s7-core-checks.md
Verdict:      no support. The interval rules out rises above about 15.6 percent, not smaller ones   source: gate 7
Causal:       not permitted (HonestDiD M-bar = 1: [-1.256, 1.196])   source: tab-s7-honestdid.md
Robustness:   sign kept in 21 of 30 variants; REG_B ranks 43 of 77 estimable placebo domains   source: gate 7; tab-s7-placebo-domains.md
```

```
H4b (Brexit; channel part)
Prediction:   (i) independent local hires rise in REG_B; (ii) the local parent-origin share among local REG_B hires does not rise
Criterion:    (i) term > 0, score bootstrap by dyad, one-sided; (ii) two-sided p < 0.05 would count as evidence against
Estimate:     (i) -0.101 [-0.177, -0.026], dyad-clustered; (ii) -0.121 [-0.981, 0.738]   source: tab-s7-confirmatory.md; tab-s7-secondary.md
Effect size:  (i) -9.6% [-16.2, -2.6]; -7.07 pp at 0.733; (ii) -11.4% [-62.5, 109.1]
Decisive p:   (i) 0.916 (one-sided; two-sided 0.170); (ii) 0.791 (two-sided); Holm p 1.000
Verdict:      no support. (i) points against the prediction; its dyad interval excludes zero, but the decisive bootstrap does not (two-sided 0.170), so it is not evidence against by the plan's rule   source: gate 7
Robustness:   sign kept in 28 of 28 variants (negative)   source: gate 7
```

```
C1 (Brexit; mobility channel, competing account)
Prediction:   (a) the local share rises in exposed IJVs from 2021; (b) international parent-origin hires from a foreign parent's home country fall
Criterion:    p_C1 = max of the one-sided score-bootstrap p-values of (a) and (b)
Estimate:     (a) -0.058 [-0.128, 0.012]; (b) -0.710 [-1.530, 0.110], dyad-clustered
Effect size:  (a) -5.6% [-12.0, 1.3], -3.48 pp at 0.619; (b) -50.8% [-78.4, 11.6], -1.82 pp at 0.036
Decisive p:   p_C1 0.958 ((a) 0.958, (b) 0.128); Holm p 1.000
Core checks:  level-specific signs fail for (a): negative at three of four levels   source: tab-s7-core-checks.md
Verdict:      no support. (a) moves against the prediction (two-sided 0.087, not evidence against by the rule); (b) points the predicted way but rests on 87 events in treated cells   source: gate 7
Robustness:   sign kept in 26 of 27 variants (a) and 25 of 25 (b)   source: gate 7
```

## Pre-trends and identification (S13)

Source `tab-s7-pretrend.md` (pooled 2010-2012 lead against 2013-2015; rule:
fail if bootstrap p < 0.10):

| Test | Pooled lead | Bootstrap p | Rule | Detectable trend per year (80% power) | Implied bias |
|---|---|---|---|---|---|
| H4a | -0.013 | 0.879 | pass | 0.070 | 0.732 |
| H4b (i) | -0.035 | 0.763 | pass | 0.086 | 0.906 |
| C1 (a) | -0.010 | 0.698 | pass | 0.019 | 0.196 |
| C1 (b) | 0.143 | 0.502 | pass | 0.129 | 1.358 |

The rule passes everywhere but has little power. Leads are shown pooled
because 10, 16 and 16 exposed REG_B cells have a positive denominator in
2010, 2011 and 2012 (display rule: fewer than 25) (gate 7). For C1 (b) the
2010-2015 slope excludes zero (-0.123 [-0.233, -0.013]), reported, not
deciding. H4a anticipation term 2016-2020: 0.038 [-0.062, 0.138], one-sided
p 0.209 (`tab-s7-secondary.md`). HonestDiD at M-bar = 1 for H4a:
[-1.256, 1.196] (`tab-s7-honestdid.md`).

## Bounds for unobserved histories (gate 7, decision 4)

Source `tab-s7-robustness-static.md`, items 10 and 16 (three-year entrant
window unless noted):

| Test | Unknown counted as independent | Unknown counted as parent-origin |
|---|---|---|
| H1 | 0.239 [0.174, 0.304] | -0.071 [-0.175, 0.033] |
| H3 | 0.202 [0.131, 0.272] (as local independent) | -0.059 [-0.163, 0.044] (as local parent-origin) |

Entrant windows of one and five years give the same pattern (H1 parent-origin
bound -0.083 and -0.069; H3 -0.070 and -0.058). The share with no observed
history falls with coordination dependence: -0.139 [-0.238, -0.040] on the
H1 sample (item 16). Wording for the manuscript: the sign of H1 and H3 is not
identified without an assumption about unobserved histories; under the plan's
assumption (they leave the denominator) both are supported.

## Other robustness readings

- Outside raters' scores (`role_k50` grain): H1 0.133 [0.070, 0.196]; H3
  0.117 [0.058, 0.177]; H2 0.003 [-0.006, 0.012] (`tab-s7-robustness-static.md`, item 6).
- Revelio `role_k10` functions in place of domains: H1 0.062 [-0.041, 0.164];
  H2 0.031 [0.007, 0.054]; H3 0.111 [0.015, 0.206] (item 5).
- Resource dependence (available case): H1 slope 0.257 against 0.226 on the
  same sample; H3 0.205 against 0.181 (item 19).
- `coord_dependence` (O\*NET) correlates rho = 0.134 with the raters'
  parent-coordination scale (local embeddedness 0.722) (gate 7, known
  weaknesses).
- H4a and H4b (i) restricted to 2015 on with a coverage ratio (robustness 14):
  -0.451 and -0.681; that sample has only 2015 as its pre-period (gate 7).

## Exploratory (no label, reported apart)

H1 levels: `coord_role` 0.600 [0.535, 0.665], +82.2% [70.7, 94.5], 5.01 pp at
the mean share; 22,495 cells, 1,598 IJVs; IJV-clustered; no permutation, no
multiple-testing adjustment (`tab-s7-h1-levels-exploratory.md`).

## Observed against planned

| Test | Prediction (plan) | Result | Verdict |
|---|---|---|---|
| H1 | parent-origin share rises with coordination dependence | positive slope, decisive p 0.003, Holm 0.015; sign turns negative if unknown histories are counted as parent-origin | support, conditional on the treatment of unobserved histories |
| H2 | local share rises with local embeddedness | slope near zero, p 0.136 | no support |
| H3 | local parent-origin share among local hires rises with coordination dependence; weaker without a host-country parent | positive slope, p 0.002, Holm 0.012; boundary condition not borne out; sign turns negative under the opposite bound | support, conditional; boundary not supported |
| H4a | local share rises more in REG_B in exposed IJVs from 2021 | near zero, p 0.466 | no support |
| H4b | independent local hires rise in REG_B; parent-origin share among local REG_B hires does not rise | (i) negative, against the prediction, p 0.916 (two-sided 0.170, not evidence against); (ii) not distinguishable from zero | no support |
| C1 | local share rises and home-country international parent-origin hires fall in exposed IJVs | (a) negative, against the prediction (two-sided 0.087, not evidence against); (b) negative as predicted, p 0.128 | no support |

## Deviations from the plan

All accepted by the PI at gate 7 on 2026-12-01 (`docs/decisions.md`, gate 7,
decision 1b); full text in `reviews/gate-7-results.md`, "Departures".

| # | Departure | Kind | Reported as |
|---|---|---|---|
| 1 | `n_geo` as denominator and offset of H2, H4a, H4b (i), C1 | reading (gate 6) | planned |
| 2 | H4 core check (c) with the narrow 16-code list | reading | planned |
| 3 | pre-trend checks on the H4b (i) and C1 outcomes | reading | planned |
| 4 | HonestDiD with one pooled pre-period and bootstrap covariance | reading | planned |
| 5 | trend-adjusted estimate identified on 2010-2015 | reading | planned |
| 6 | permutation among the domains in the estimation sample | reading | planned |
| 7 | separation flag for binary terms (written after the C1 (c) estimate was seen) | forced; result known | secondary (C1 (c)) |
| 8 | `role_k10` in place of the nine functions (robustness 5) | forced (gate 6) | robustness |
| 9 | continuous REG measure on the narrow domain panel (robustness 9) | forced | robustness |
| 10 | entrant windows 1 and 5 in the bounds | reading | robustness |
| 11 | 13d control group on the ultimate owner's basis | reading | robustness |
| 12 | coverage ratio as a sample restriction (robustness 14) | forced (design) | robustness |
| 13 | robustness 17 for C1 (b), robustness 6 (`kim2003global`) and the BoardEx cross-check not run | not run | disclosed |
| 14 | nothing pending | n/a | n/a |
| 15 | no `.docx` tables; Word via Quarto | forced (software) | n/a |
| 16 | stake bands for C1 | added check | supplement |

## Open items for drafting

- Manuscript table and figure numbering (`manuscript/tables/numbering.md`)
  waits for the drafting order of the results section.
- `[DATA: number of IJVs with a host-country parent and at least one parent in Revelio]`
  from gate 5, A4 is answered by the H3 sample above only for the estimation
  sample (1,016 IJVs); the frame-level count is in the gate 6 file if needed.
