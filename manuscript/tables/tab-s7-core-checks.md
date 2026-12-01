**Core checks (part B, section 3)**

|Test    |Variant                           |Estimator |Estimate |95% CI           |AME or pp |Cells used |Same sign as baseline |
|:-------|:---------------------------------|:---------|:--------|:----------------|:---------|:----------|:---------------------|
|H1      |fractional logit                  |frac      |0.284    |[0.213, 0.354]   |1.43      |68,383     |TRUE                  |
|H1      |linear, weighted                  |lin       |0.005    |[0.003, 0.006]   |0.45      |251,401    |TRUE                  |
|H1      |linear, unweighted                |linu      |0.006    |[0.003, 0.008]   |0.56      |251,401    |TRUE                  |
|H1      |without imputed-score positions   |pois      |0.234    |[0.172, 0.295]   |1.59      |60,822     |TRUE                  |
|H1      |5-hires cell rule                 |pois      |0.209    |[0.152, 0.265]   |1.31      |27,695     |TRUE                  |
|H2      |fractional logit                  |frac      |0.057    |[-0.043, 0.156]  |          |253,115    |TRUE                  |
|H2      |linear, weighted                  |lin       |0.006    |[-0.005, 0.017]  |0.61      |306,055    |TRUE                  |
|H2      |linear, unweighted                |linu      |0.002    |[-0.010, 0.014]  |0.20      |306,055    |TRUE                  |
|H2      |without imputed-score positions   |pois      |0.008    |[-0.008, 0.025]  |0.61      |273,636    |TRUE                  |
|H2      |5-hires cell rule                 |pois      |0.011    |[-0.006, 0.028]  |0.80      |106,843    |TRUE                  |
|H3      |fractional logit                  |frac      |0.240    |[0.166, 0.315]   |1.27      |51,152     |TRUE                  |
|H3      |linear, weighted                  |lin       |0.004    |[0.002, 0.006]   |0.39      |216,596    |TRUE                  |
|H3      |linear, unweighted                |linu      |0.004    |[0.002, 0.006]   |0.43      |216,596    |TRUE                  |
|H3      |without imputed-score positions   |pois      |0.191    |[0.125, 0.257]   |1.34      |45,353     |TRUE                  |
|H3      |5-hires cell rule                 |pois      |0.174    |[0.104, 0.245]   |1.12      |22,171     |TRUE                  |
|H4a     |fractional logit                  |frac      |0.033    |[-0.650, 0.716]  |0.26      |51,209     |TRUE                  |
|H4a     |linear, weighted                  |lin       |0.002    |[-0.069, 0.074]  |0.25      |73,175     |TRUE                  |
|H4a     |linear, unweighted                |linu      |-0.016   |[-0.104, 0.073]  |-1.57     |73,175     |FALSE                 |
|H4a     |narrow REG list                   |pois      |0.073    |[-0.209, 0.355]  |3.78      |68,950     |TRUE                  |
|H4a     |5-hires cell rule                 |pois      |0.030    |[-0.199, 0.258]  |1.57      |19,755     |TRUE                  |
|H4b (i) |fractional logit                  |frac      |-0.662   |[-1.396, 0.072]  |-5.12     |45,123     |TRUE                  |
|H4b (i) |linear, weighted                  |lin       |-0.063   |[-0.119, -0.008] |-6.33     |62,008     |TRUE                  |
|H4b (i) |linear, unweighted                |linu      |-0.057   |[-0.157, 0.043]  |-5.70     |62,008     |TRUE                  |
|H4b (i) |narrow REG list                   |pois      |-0.112   |[-0.226, 0.001]  |-6.91     |59,109     |TRUE                  |
|H4b (i) |5-hires cell rule                 |pois      |-0.118   |[-0.190, -0.046] |-8.91     |16,519     |TRUE                  |
|C1 (a)  |fractional logit                  |frac      |-0.276   |[-0.568, 0.016]  |-3.13     |46,010     |TRUE                  |
|C1 (a)  |linear, weighted                  |lin       |-0.035   |[-0.073, 0.004]  |-3.49     |52,560     |TRUE                  |
|C1 (a)  |linear, unweighted                |linu      |-0.038   |[-0.064, -0.011] |-3.75     |52,560     |TRUE                  |
|C1 (b)  |fractional logit                  |frac      |-0.849   |[-1.832, 0.133]  |-1.38     |3,246      |TRUE                  |
|C1 (b)  |linear, weighted                  |lin       |-0.002   |[-0.006, 0.001]  |-0.24     |52,560     |TRUE                  |
|C1 (b)  |linear, unweighted                |linu      |-0.005   |[-0.017, 0.007]  |-0.47     |52,560     |TRUE                  |
|C1 (a)  |level-specific: executive         |pois      |0.006    |[-0.195, 0.207]  |          |51,638     |TRUE                  |
|C1 (a)  |level-specific: middle_management |pois      |-0.039   |[-0.136, 0.058]  |          |51,638     |FALSE                 |
|C1 (a)  |level-specific: professional      |pois      |-0.052   |[-0.145, 0.040]  |          |51,638     |FALSE                 |
|C1 (a)  |level-specific: operational       |pois      |-0.065   |[-0.145, 0.014]  |          |51,638     |FALSE                 |

Note: Each row re-estimates the decisive term under one core check. pois: Poisson with offset; frac: fractional logit (feglm, quasibinomial logit, weights = denominator; AME in percentage points by prediction); lin and linu: linear model of the share, weighted by the denominator and unweighted (coefficient x 100 = pp). Static: two-way (IJV, domain) clustered intervals; H4 and C1: dyad-clustered. The narrow-list row re-estimates H4 on the domain panel with the 16-code REG domain (reading: after the switch to the broad list the narrow list is the alternative list of core check (c)). Pre-trend rows in tab-s7-event-study.
