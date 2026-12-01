# Stage 7 recovery check, null world (simulated data only)

**Simulated data only. Nothing in this file is a result about IJVs.** Generator: `code/R/tests/synthetic_stage7_panels.R` (stage 5 generator plus a level panel); estimation code: `code/R/04_estimate.R synthetic` with `code/R/functions/estimation.R`, the same code path as the real run.

Built 2026-12-01 10:39; B = 99 permutations, 999 bootstrap draws (reduced for the simulation); share of capped local-share draws 0.002.

Recovered: |estimate - planted| < 4 SE (two-way SE for the static tests, which understate the sampling SD by 20 to 43 percent in the stage 5 simulation; dyad SE for the shock tests). Detected: decisive p < 0.05 where an effect is planted.

|test              | planted|     est|    se|      z|     p|recovered |detected |note                                                                                                  |
|:-----------------|-------:|-------:|-----:|------:|-----:|:---------|:--------|:-----------------------------------------------------------------------------------------------------|
|H1                |       0|   0.107| 0.032|  3.346| 0.040|TRUE      |NA       |composite of 0.15 on intl parent-origin hires (stage 5 simulation mean 0.143)                         |
|H2                |       0|   0.039| 0.016|  2.413| 0.050|TRUE      |NA       |                                                                                                      |
|H3                |       0|   0.032| 0.061|  0.530| 0.320|TRUE      |NA       |                                                                                                      |
|H3 no host parent |       0|  -0.133| 0.132| -1.008|    NA|TRUE      |NA       |                                                                                                      |
|H4a               |       0|   0.141| 0.078|  1.811| 0.051|TRUE      |NA       |                                                                                                      |
|H4b (i)           |       0|   0.116| 0.107|  1.085| 0.168|TRUE      |NA       |close to H4a: local parent-origin hires are a small part of local hires                               |
|H4b (ii)          |       0| -13.382| 1.365| -9.804| 0.287|NA        |NA       |planted channel 0 &#124; separated: no outcome event in the treated cells, coefficient not identified |
|C1 (a)            |       0|  -0.002| 0.019| -0.114| 0.545|TRUE      |NA       |                                                                                                      |
|C1 (b)            |       0|  -0.013| 0.076| -0.169| 0.430|TRUE      |NA       |planted -0.40 on intl parent-origin share plus the induced fall of the intl share                     |
|H1 levels         |       0|   0.018| 0.026|  0.709| 0.239|TRUE      |NA       |exploratory                                                                                           |

Holm family: H1 0.240, H2 0.250, H3 0.640, H4a 0.250, H4bi 0.504, C1 0.640. Classifications: H1 = partial support; H2 = no support; H3 = no support; H4a = no support; H4b = no support; C1 = no support.

Pre-trend rule (H4a): pooled lead -0.044, bootstrap p 0.676 (pass). HonestDiD M-bar = 1 excludes zero: FALSE.

## Paired check (same seed, so the same domain and pair random effects in both worlds)

The two worlds share every random draw except the planted effects, so the difference of the two estimates isolates the planted effect.

|test              | planted_effect| est_effect| est_null|   diff|
|:-----------------|--------------:|----------:|--------:|------:|
|H1                |          0.143|      0.242|    0.107|  0.135|
|H2                |          0.050|      0.089|    0.039|  0.050|
|H3                |          0.150|      0.155|    0.032|  0.123|
|H3 no host parent |          0.000|     -0.030|   -0.133|  0.103|
|H4a               |          0.300|      0.399|    0.141|  0.258|
|H4b (i)           |          0.300|      0.408|    0.116|  0.292|
|H4b (ii)          |          0.000|    -15.346|  -13.382| -1.965|
|C1 (a)            |          0.100|      0.080|   -0.002|  0.082|
|C1 (b)            |         -0.554|     -0.422|   -0.013| -0.409|
|H1 levels         |          0.300|      0.326|    0.018|  0.308|

Overall: PASS
