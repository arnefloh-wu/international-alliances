# Gate 7: Results

Status: APPROVED WITH CHANGES
Approved by: Arne Floh, 2026-12-01, in chat
Stage: 7 Estimation (`/estimate`)
Agent: quant-analyst
Date produced: 2026-12-01

Specification: `reviews/gate-5-pre-analysis-plan.md` (tag `pap-v1.0`) with the 2026-12-01 amendments, correction and gate 6 readings in `docs/decisions.md` (tag `pap-v1.1`). Data: the `-v2` panels only (gate 6, approved with changes). Every number below was copied from a script output: `manuscript/tables/tab-s7-*.md`, `data/synthetic/stage7-synthetic-2026-12-01/*/recovery-*.md`, or the result files in `data/interim/stage7/` (gitignored). The rendered report is `code/quarto/analysis-report.html` and `.docx` (gitignored builds of `analysis-report.qmd`).

## Deliverables

| Deliverable | Path | Notes |
|---|---|---|
| Model library | `code/R/functions/estimation.R` (rewritten) | specs, model data, Poisson/fractional/linear fits, cluster score bootstrap (null imposed, both directions), bootstrap covariance, permutation over domains (parallel), event study, HonestDiD, decision rules, table and figure writers; built on the stage 5 helpers in `simulate_domain_panel.R` |
| Legacy helpers | `code/R/functions/estimation_legacy.R` (renamed from the old `estimation.R`, labeled legacy) | kept only because `code/R/tests/check_estimate_recovery.R` (stage 5 record) sources it; its `source()` line was updated |
| Baseline | `code/R/04_estimate.R` (rewritten) | steps `static perm shock c1 levels final`; results in `data/interim/stage7/*.rds` |
| Robustness | `code/R/05_robustness.R` (rewritten) | steps `static shock c1 placebo pending bands tables`; items 1 to 19 of part B, section 5, in the plan's numbering, plus the block checks and part C's stake bands |
| Synthetic twins | `code/R/tests/synthetic_stage7_panels.R` (new) | planted effects, effect and null worlds, same columns as the v2 panels, level-panel generator for C1 |
| Recovery reports (simulated only) | `data/synthetic/stage7-synthetic-2026-12-01/effect/recovery-effect.md`, `null/recovery-null.md` | both PASS; paired effect-minus-null check |
| Tables | `manuscript/tables/tab-s7-{confirmatory,samples,core-checks,pretrend,event-study,honestdid,secondary,h1-levels-exploratory,robustness-static,robustness-shock,robustness-c1,placebo-domains,stake-bands}.md` and `.tex` | `.tex` via `modelsummary::datasummary_df`; no `.docx` (see deviations) |
| Figures | `manuscript/figures/fig-s7-{event-study-h4a,event-study-h4bi,event-study-c1a,event-study-c1b,honestdid-h4a,static-coefficients,placebo-domains,robustness-forest}.png` and `.pdf` | |
| Report | `code/quarto/analysis-report.qmd` | rendered to HTML and Word with quarto 1.5 (renders succeed; Dropbox sometimes locks the temporary `_files` folder during cleanup, which only needs a rerun) |

Run order (repository root): `Rscript code/R/04_estimate.R synthetic`, `Rscript code/R/05_robustness.R synthetic`, then `Rscript code/R/04_estimate.R real`, `Rscript code/R/05_robustness.R real`, then `quarto render code/quarto/analysis-report.qmd`. Real run times on the PI's computer: 04 about 3 minutes, 05 about 5 minutes (12 workers for the permutations and placebo domains).

## S13 pre-trends (reported before any result that could be read causally)

| Test | Pooled lead 2010-2012 | Bootstrap p (two-sided) | Rule (p >= 0.10) | Detectable trend per year (80% power) | Implied bias |
|---|---|---|---|---|---|
| H4a | -0.013 | 0.879 | pass | 0.070 | 0.732 |
| H4b (i) | -0.035 | 0.763 | pass | 0.086 | 0.906 |
| C1 (a) | -0.010 | 0.698 | pass | 0.019 | 0.196 |
| C1 (b) | 0.143 | 0.502 | pass | 0.129 | 1.358 |

The leads are shown pooled because 10, 16 and 16 exposed `REG_B` cells have a positive denominator in 2010, 2011 and 2012 (display rule: fewer than 25). The rule passes everywhere, but the test has little power: the H4a test detects a linear differential trend of 0.070 per year only with 80 percent power, and such a trend would bias H4a by about 0.73 on the log scale; smaller trends go undetected more often. The second condition for causal wording, the HonestDiD relative-magnitude set at M-bar = 1, does not exclude zero for H4a (-1.256 to 1.196). **Causal language for H4 is therefore not permitted** (plan, section 2, rule 1; PI decision of 2026-11-25). The anticipation term 2016-2020 is 0.038 [-0.062, 0.138], one-sided bootstrap p 0.209, so the anticipation clause does not apply. For C1 (b) the 2010-2015 slope (-0.123 [-0.233, -0.013]) excludes zero although the decisive pooled test passes; this is reported, not deciding.

## Results against the pre-registered criteria

Holm over the six family members (H1, H2, H3, H4a, H4b test (i), C1) at alpha 0.05. Estimates are Poisson coefficients (log share) with 95 percent intervals: two-way (IJV, domain) for H1 to H3, dyad-clustered for H4 and C1.

| Test | Criterion (decisive p) | Estimate [95% CI] | Effect size | p one-sided | Holm p | Core checks | Verdict |
|---|---|---|---|---|---|---|---|
| H1 | `coord_dependence` slope > 0, permutation over domains | 0.226 [0.170, 0.282] | +25.3% [18.5, 32.5] per SD; +23.6% per domain IQR; +1.49 pp [1.09, 1.91] at mean share 0.059 | 0.003 | 0.015 | all hold | **support** |
| H2 | `local_embeddedness` slope > 0, permutation | 0.008 [-0.007, 0.024] | +0.8% per SD, +0.8% per IQR (small by the 5 percent reading); +0.61 pp at 0.724 | 0.136 | 0.544 | all hold (signs) | **no support** |
| H3 | `cd_host` slope > 0, permutation | 0.187 [0.129, 0.245] | +20.5% [13.7, 27.8] per SD; +19.2% per IQR; +1.27 pp [0.85, 1.72] at 0.062 | 0.002 | 0.012 | all hold | **support** |
| H4a | exposed x post x `REG_B` > 0, score bootstrap by dyad | 0.006 [-0.133, 0.145] | +0.6% [-12.4, 15.6]; +0.36 pp at the exposed 2010-2015 mean 0.585 | 0.466 | 1.000 | all hold | **no support** |
| H4b | (i) independent local hires > 0, bootstrap; (ii) parent share among local not positive (two-sided p < 0.05 would be evidence against) | (i) -0.101 [-0.177, -0.026]; (ii) -0.121 [-0.981, 0.738] | (i) -9.6% [-16.2, -2.6]; (ii) -11.4% [-62.5, 109.1] | (i) 0.916 (two-sided 0.170); (ii) two-sided 0.791 | 1.000 | all hold | **no support** |
| C1 | (a) local share up and (b) home-country intl parent-origin share down, p_C1 = max | (a) -0.058 [-0.128, 0.012]; (b) -0.710 [-1.530, 0.110] | (a) -5.6%; (b) -50.8% [-78.4, 11.6] | (a) 0.958; (b) 0.128; p_C1 0.958 | 1.000 | level-specific signs fail (negative at three of four levels) | **no support** |

Readings in plain terms. H1 and H3 hold as associations between domains inside the same IJV-year: domains whose occupations coordinate more draw more hires from the parents' groups, overall and among local hires in IJVs with a host-country parent. H2 finds no gradient of the local share in local embeddedness. Neither H4 part finds a differential rise of local hiring in the regulatory domain of exposed IJVs after 2021; the H4a interval rules out rises above about 15.6 percent, which covers the 23 to 26 percent rises the plan's simulation could detect, but not smaller ones. H4b (i) points in the opposite direction; its dyad-clustered interval excludes zero but the decisive bootstrap does not (two-sided p 0.170), so it is not evidence against by the plan's rule. C1 (a) moves against the prediction (two-sided bootstrap p 0.087, not evidence against by the rule); C1 (b) points the predicted way but rests on 87 events in treated cells.

Secondary results (no label): the H3 slope without a host-country parent is 0.168 [0.080, 0.256], so the boundary difference is -0.019 [-0.108, 0.071] (one-sided two-way p 0.340; 107 no-host IJVs contribute, so clustered errors apply; score bootstrap by IJV 0.363): the boundary condition is not borne out. C1 (c) (Rule C) diverges (quasi-separation: 6 events in control-linked treated cells; score-bootstrap two-sided p 0.045). Exploratory: H1 levels, `coord_role` 0.600 [0.535, 0.665] (+82.2%), IJV-clustered, no label.

## Robustness (part B, section 5)

Ran: 1 (fractional logit, linear weighted and unweighted, samples side by side), 2 (score bootstraps; H3 boundary bootstrap by IJV reported though 107 >= 50 no-host IJVs contribute), 3 (IJV clustering, permutation, `dyad_all`), 4 (5 hires; 3 and 10 employees), 5 (`role_k50`; `role_k10` in place of the nine functions), 6 (broad sets, level scale, outside raters), 7 (imputed and lookup-coded positions dropped), 8 (`job_zone`; shock x `job_zone`), 9 (narrow list; continuous `law_gov_importance`; moderation form, secondary), 10 (entrants by place of education; entrant windows 1 and 5 in the bounds), 11, 12, 13a, 13b strategic, 13c, 13d Orbis listing and owner basis, 13e threshold 30, 14, 15a to 15g (GB-IE contrast and Ireland excluded, level gradient and seniority term, Rule C and Rule L, onset 2016, placebos: onset 2013, third-country pairs, every domain in place of `REG_B`, IJVs formed before 2016, H2 without exposed years from 2016), 16 (selection outcome and bounds), 17 (origin windows 1 and 5), 18 (level mapping b, seniority linear term), 19 (resource dependence, available and complete case, log ratio), and part C's stake bands.

Capital IQ part of 13d, run on 2026-12-01 after the listing table arrived (`data/processed/ijv-listing-ciq-v1.parquet`, `flag_listed_any`, from `code/R/03b_listing_ciq.R`). **Capital IQ listing rule proposed, not yet accepted by the PI.** With every IJV flagged by `flag_listed_any` dropped: H1 0.226 [0.175, 0.277]; H2 0.011 [-0.005, 0.026]; H3 0.190 [0.130, 0.249] (two-way intervals); H4a -0.076 [-0.254, 0.103], one-sided bootstrap p 0.817; H4b (i) -0.184 [-0.428, 0.060], p 0.945 (two-sided 0.111); C1 (a) -0.098 [-0.172, -0.024], p for a rise 0.984 (two-sided 0.043); C1 (b) -0.597 [-1.422, 0.228], p for a fall 0.182 (dyad intervals; 146, 109, 282 and 41 exposed IJVs). Every sign matches the baseline except H4a (near zero in both). Rows in `tab-s7-robustness-static.md`, `-shock.md` and `-c1.md`, labeled with the proposal status.

13e, usability threshold of 10 employees, run on 2026-12-01 by the orchestrator (`Rscript code/R/05_robustness.R real p13e tables`) on the rebuilt combined u10 panels (472 exposed IJVs in 28 pairs, 4,018 controls in 698 dyads). Every estimate equals the baseline to three decimals: H1 0.226, H2 0.008, H3 0.187, H4a 0.006 (bootstrap p 0.467), H4b (i) -0.101 (p 0.912), C1 (a) -0.058 [-0.128, 0.012] (p 0.955), C1 (b) -0.710 [-1.530, 0.110] (p 0.120). Under the 5-employee cell rule the added IJVs (10 to 19 Revelio employees) almost never form cells in the domain models: they add at most one IJV and two used cells (H1 68,420 against 68,418; H3, H4a and H4b (i) identical). The level panel is the exception: C1 (a) gains 138 IJVs, 11 of them exposed, and 395 cells (52,033 against 51,638), and its estimate still does not change at three decimals; C1 (b) gains one IJV. 13e is therefore informative mainly for C1 (a).

13b, `core` (9,644 IJVs), run on 2026-12-01 by the orchestrator (`Rscript code/R/05_robustness.R real p13b tables`): H1 0.229 [0.172, 0.286]; H2 0.017 [0.001, 0.033]; H3 0.199 [0.141, 0.257] (two-way intervals); H4a -0.020 [-0.082, 0.041], one-sided bootstrap p 0.719 (275 exposed IJVs in 27 dyads; 51 with `REG_B` cells in both periods, 17 pairs); H4b (i) -0.066 [-0.141, 0.010], p 0.918; C1 (a) -0.046 [-0.103, 0.011], p 0.954; C1 (b) -0.531 [-1.079, 0.017], p for a fall 0.077 (dyad intervals). Signs match the baseline except H4a (near zero in both). How to read it: `core` adds 2,184 IJVs, 2,148 of them from the Capital IQ prior co-ownership route, which gate 4 (decision 6, `docs/decisions.md` 2026-11-24) kept out of the analysis sample because audits found it mostly sequential acquisitions (about 5 of 25 plausible JVs); many are no longer joint ventures. 13b therefore tests whether the results survive adding units that are mostly not IJVs, and it is the robustness sample the plan names, nothing more. For H2 the two-way interval in `core` excludes zero (one-sided two-way p 0.019). Under the plan this does not change the H2 verdict: robustness results cannot raise a classification (part B, section 3); the decisive H2 test is the permutation over domains, which is not run for robustness variants, and two-way errors over-rejected in the stage 5 simulation (one-sided size 0.078 to 0.114 at a nominal 0.05); and the estimate stays small by the plan's 5 percent reading (about 1.6 percent of the share across the domain interquartile range). It is reported as a robustness result in which the H2 point estimate is larger and more precise in a sample dominated by former JVs.

Could not run: 6, the `kim2003global` function ordering (not recorded in the repository; needs the ordering and a mapping decision, see PI decisions); 17 for C1 (b) (`n_intl_parent_home` has no window variant); the BoardEx cross-check named in the H1 levels block (not in the panels; descriptive, exploratory part).

Main readings (classifications unchanged; robustness cannot raise one). Sign kept in 36 of 39 variants for H1, 26 of 28 for H2, 34 of 37 for H3, 21 of 30 for H4a, 28 of 28 for H4b (i), 26 of 27 for C1 (a), 25 of 25 for C1 (b) (counts include 13b, 13e and the Capital IQ part of 13d). The bounds for unobserved histories flip the point estimates of H1 and H3 to negative (H1 -0.071 [-0.175, 0.033]; H3 -0.059 [-0.163, 0.044]) when every unknown history is counted as parent-origin, and the unobserved share is lower where `coord_dependence` is higher (-0.139 [-0.238, -0.040]); the sign of H1 and H3 thus depends on an assumption about unobserved histories. Resource dependence leaves the slopes in place (H1 0.257 against 0.226 on the same sample; H3 0.205 against 0.181), so the plan's coordination reading holds. At the `role_k10` grain the H1 slope is 0.062 [-0.041, 0.164]; with the raters' scores 0.133 [0.070, 0.196] (H3 0.117 [0.058, 0.177]). `REG_B` ranks 43 of 77 estimable placebo domains. H4a and H4b (i) restricted to 2015 on with a coverage ratio (robustness 14) turn clearly negative (-0.451 and -0.681); that sample has only 2015 as its pre-period.

## Departures from the pre-analysis plan

Labels follow part B, section 6. Results were known when the items marked (*) were settled; all others were fixed in code on the simulated panels before the real run.

1. Accepted reading (gate 6, reading 3): `n_geo` is the denominator and offset of H2, H4a, H4b (i) and both C1 outcomes (the plan's formulas write `log(n_obs)`); samples need a positive `n_geo`.
2. Reading: after the switch of the H4 measure to the broad list (decision of 2026-11-25), H4 core check (c) ("same sign with the broad REG list") is read as "same sign with the narrow 16-code list". It holds for both H4 tests, so the reading does not affect any classification.
3. Reading: the pre-trend core check of H4b is applied to an event study of the H4b (i) outcome; the C1 pre-trend check to both C1 outcomes. All pass.
4. Reading: HonestDiD uses one pre-period (pooled lead) and ten later periods 2016-2025 with the target the mean of 2021-2025; the covariance comes from the unrestricted cluster score bootstrap (Rademacher, 9,999 draws), which equals the CR0 sandwich in expectation.
5. Reading: the trend-adjusted estimate identifies the linear differential trend on 2010-2015 using separate indicators for every year from 2016, and reports the mean 2021-2025 deviation (contrasts keep it a single coefficient for the score bootstrap).
6. Reading: the permutation reassigns score rows among the domains present in the estimation sample (96 of 98 for H1 and H3; 98 for H2).
7. Forced deviation (*): fixest 0.14 has no separation check for regressors. A binary term with no outcome event, or with an estimate beyond +/-10 on the log scale, is flagged as separated (C1 (c), some robustness rows); its estimate is reported as not finite and the score test, which does not need a finite estimate, is reported. The rule was written after the C1 (c) estimate of -27.5 was seen; it changes no confirmatory result.
8. Forced deviation (accepted at gate 6, reading 2): robustness 5 uses Revelio's `role_k10` functions in place of the nine project functions.
9. Forced deviation: robustness 9's continuous measure "without the REG carve-out" uses the narrow domain panel (no panel without a carve-out exists).
10. Reading: robustness 10's entrant windows of one and five years enter the unknown-history bounds (entrants by place of education exist for the three-year window only).
11. Reading (gate 6 left it to stage 7): the S13 control group on the ultimate owner's basis (13d) is Orbis-sourced IJVs with known `exposed_guo`, hosted in the S13 set, excluding IJVs exposed on the direct basis only.
12. Forced (design): robustness 14's coverage ratio is IJV-year level and is absorbed by IJV x year effects in H1 to H4; there it acts as a sample restriction (2015 on, ratio observed).
13. Not built: robustness 17 for C1 (b); not run: robustness 6 `kim2003global`; BoardEx cross-check (H1 levels).
14. Pending: none (13b and 13e ran on 2026-12-01). The Capital IQ part of 13d ran with the listing rule proposed by the data-engineer, which the PI has not yet accepted; its result is labeled so and is not final until the rule is accepted.
15. Forced (software): no `.docx` tables, because neither `flextable` nor `pandoc` for R is installed (nothing was installed); tables are `.md` and `.tex`, and the Word version of the report comes from Quarto.
16. Added check, not an analysis: the stake bands of part C, section 2 (reporting rule) are reported for C1 (`tab-s7-stake-bands`).

No exploratory analysis was added. No measure was changed (O\*NET element 4.C.1.b.1.f stays in `local_embeddedness`).

## Quality checks run

- Simulated recovery (`04_estimate.R synthetic`, same code path): effect world PASS (estimates within 4 SE of planted values; every planted effect detected at p < 0.05); null world PASS. The worlds share their random draws, and the paired differences recover the planted values (H1 0.135 vs 0.143, H2 0.050 vs 0.050, H3 0.123 vs 0.150, H4a 0.258 vs 0.300, H4b (i) 0.292 vs 0.300, C1 (a) 0.082 vs 0.100, C1 (b) -0.409 vs -0.554, H1 levels 0.308 vs 0.300). The null world's H1 estimate (0.107, permutation p 0.04 with 99 draws) comes from that seed's domain random effects, which also lift the effect world's estimate; across eight other seeds the H1 and H2 estimators averaged 0.149 and 0.057 against 0.143 and 0.05. H4b (ii) separates in both simulated worlds (no event in treated cells), which led to the separation flag.
- Pipeline equivalence: the H4a estimate from `prep()` equals a direct `fepois` on the simulator's own columns (0.399 and 0.175 for the anticipation term).
- Sample counts reproduce the gate 6 structure counts: H1 264,689 cells with a positive denominator, H2 323,111.
- Every table note states estimator, fixed effects, clustering, sample and cell rule; estimates come with 95 percent intervals, percent and percentage-point effects; AMEs for the fractional logit.
- Licensed data: tracked outputs hold estimates and aggregate counts only; no IJV id or name, no person-level row, no Revelio role label (the placebo table lists public SOC minor-group codes and `REG_B`).
- Seeds: `set.seed(20261125)` before every permutation and bootstrap.

## Known weaknesses and uncertainties

- `coord_dependence` (O\*NET) correlates only rho = 0.134 with the raters' parent-coordination scale (local embeddedness 0.722): H1 and H3 support coordination in general, not dependence on the parents.
- Parent-origin hires are rare (about 1.3 percent of hires): the Poisson models of H1 and H3 use 68,418 of 264,689 and 51,193 of 229,685 cells with a positive denominator (IJV-years without any such hire drop), and H4b (ii) rests on 23 events in treated cells.
- H4 rests on few exposed IJVs: 31 in 15 pairs at the gate 6 count, 25 in 11 pairs with `REG_B` cells in both periods in the H4a estimation sample; the pre-trend test has little power.
- 25.9 percent of main-period hires have no observed history; the bounds show that the sign of H1 and H3 is not identified without an assumption about them.
- The H3 boundary condition fails; local parent-origin includes host-country units of foreign parents' groups (gate 4, decision 8b).
- The static tests are confirmatory in direction but not blind in measurement (plan A5); the frame holds surviving IJVs only.

## Decisions required from the PI

1. Accept or amend the proposed Capital IQ listing rule (`code/R/03b_listing_ciq.R`, `flag_listed_any`), on which the Capital IQ part of 13d rests.
1b. Accept the readings and forced deviations above (items 1 to 16), in particular item 2 (narrow list as H4 core check (c)) and item 7 (separation rule, written after the C1 (c) estimate was seen).
2. Whether to pursue the `kim2003global` convergent-validity check: it needs the function ordering from the full text and a mapping to `role_k10` decided by the PI (an author judgment made after the staffing tabulations by function were seen).
3. Whether to install `flextable` (or the R `pandoc` package) for `.docx` tables, or rely on Quarto's Word output.
4. How the manuscript treats the bound result: the plan requires the sign change to be stated; the PI may want the unknown-history shares by domain shown descriptively (plan A3 item 1 already lists them as descriptive).
5. Gate 7: approve, approve with changes, or reject. No robustness item is pending; neither 13b, 13e nor the Capital IQ part of 13d can change a classification.

## Proposed changes to earlier stages

- `docs/decisions.md` (proposed entries, dated 2026-12-01, for the orchestrator to add after the PI's answer): items 2 to 7 and 9 to 12 of "Departures" as readings or deviations under the labels of part B, section 6, item 7 labeled "Deviation from the pre-analysis plan (forced; result known)".
- `.claude/agents/quant-analyst.md` and `.claude/skills/statistical-analyst/SKILL.md`: the stage 7 outputs are `04_estimate.R` and `05_robustness.R` with steps, the `tab-s7-*` and `fig-s7-*` files, and the separation check; the agent file still names H5, IJV and year fixed effects, staggered estimators and ownership-adjusted dominance, which the plan replaced.
- `data/codebook.md`: add `lgi_std` (standardized `law_gov_importance`, built at stage 7) and the expected file names of the pending `core_extra` and `u10_extra` panel outputs, so that stage 6 writes them where `05_robustness.R` looks.
- `README.md`: run order of stage 7.

## PI notes (filled in by the PI; applied by the orchestrator if status is APPROVED WITH CHANGES)

Answers given in chat on 2026-12-01, recorded by the orchestrator.

- Decision 1: the proposed Capital IQ listing rule (`flag_listed_ciq`: an equity security with an active trading item; `flag_listed_any` with the Orbis rule) is accepted. The Capital IQ part of 13d is final as reported.
- Decision 1b: readings and deviations 1 to 16 are accepted as listed, item 2 (narrow list as H4 core check (c)) and item 7 (separation rule, labeled "forced; result known") included.
- Decision 2: the `kim2003global` check (robustness 6) is not pursued; the manuscript reports it as not run, with the reason (the ordering would need a post hoc mapping to `role_k10`).
- Decision 3: no `flextable` or R `pandoc`; tables stay `.md` and `.tex`, and Word output comes from Quarto.
- Decision 4: the sign change under the unknown-history bounds is stated in the Results, and the support for H1 and H3 is framed as conditional on the treatment of unobserved histories in the abstract and the introduction as well, not only in the Results. The unknown-history shares by domain stay in the descriptives (plan A3, item 1).
- Decision 5: approved with changes. The orchestrator logs the decisions in `docs/decisions.md` and applies the proposed changes to earlier stages (agent file, statistical-analyst skill, codebook). The README run order of stage 7 was already updated on 2026-12-01 (PR 48). 
