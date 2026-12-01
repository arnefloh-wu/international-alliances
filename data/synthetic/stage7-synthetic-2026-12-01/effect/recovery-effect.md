# Stage 7 recovery check, effect world (simulated data only)

**Simulated data only. Nothing in this file is a result about IJVs.** Generator: `code/R/tests/synthetic_stage7_panels.R` (stage 5 generator plus a level panel); estimation code: `code/R/04_estimate.R synthetic` with `code/R/functions/estimation.R`, the same code path as the real run.

Built 2026-12-01 10:44; B = 99 permutations, 999 bootstrap draws (reduced for the simulation); share of capped local-share draws 0.004.

Recovered: |estimate - planted| < 4 SE (two-way SE for the static tests, which understate the sampling SD by 20 to 43 percent in the stage 5 simulation; dyad SE for the shock tests). Detected: decisive p < 0.05 where an effect is planted.

|test              | planted|     est|    se|       z|     p|recovered |detected |note                                                                                                  |
|:-----------------|-------:|-------:|-----:|-------:|-----:|:---------|:--------|:-----------------------------------------------------------------------------------------------------|
|H1                |   0.143|   0.242| 0.031|   3.230| 0.010|TRUE      |TRUE     |composite of 0.15 on intl parent-origin hires (stage 5 simulation mean 0.143)                         |
|H2                |   0.050|   0.089| 0.016|   2.495| 0.010|TRUE      |TRUE     |                                                                                                      |
|H3                |   0.150|   0.155| 0.047|   0.116| 0.010|TRUE      |TRUE     |                                                                                                      |
|H3 no host parent |   0.000|  -0.030| 0.091|  -0.328|    NA|TRUE      |NA       |                                                                                                      |
|H4a               |   0.300|   0.399| 0.065|   1.528| 0.001|TRUE      |TRUE     |                                                                                                      |
|H4b (i)           |   0.300|   0.408| 0.081|   1.334| 0.002|TRUE      |TRUE     |close to H4a: local parent-origin hires are a small part of local hires                               |
|H4b (ii)          |   0.000| -15.346| 1.226| -12.517| 0.055|NA        |NA       |planted channel 0 &#124; separated: no outcome event in the treated cells, coefficient not identified |
|C1 (a)            |   0.100|   0.080| 0.019|  -1.031| 0.002|TRUE      |TRUE     |                                                                                                      |
|C1 (b)            |  -0.554|  -0.422| 0.081|   1.628| 0.001|TRUE      |TRUE     |planted -0.40 on intl parent-origin share plus the induced fall of the intl share                     |
|H1 levels         |   0.300|   0.326| 0.023|   1.153| 0.000|TRUE      |TRUE     |exploratory                                                                                           |

Holm family: H1 0.030, H2 0.030, H3 0.030, H4a 0.006, H4bi 0.010, C1 0.010. Classifications: H1 = support; H2 = support; H3 = support; H4a = support; H4b = support; C1 = support.

Pre-trend rule (H4a): pooled lead -0.003, bootstrap p 0.977 (pass). HonestDiD M-bar = 1 excludes zero: FALSE.

Overall: PASS
