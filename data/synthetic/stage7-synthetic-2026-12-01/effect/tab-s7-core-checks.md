**Core checks (part B, section 3)**

|Test    |Variant                           |Estimator |Estimate |95% CI           |AME or pp |Cells used |Same sign as baseline |
|:-------|:---------------------------------|:---------|:--------|:----------------|:---------|:----------|:---------------------|
|H1      |fractional logit                  |frac      |0.270    |[0.202, 0.338]   |1.88      |38,156     |TRUE                  |
|H1      |linear, weighted                  |lin       |0.009    |[0.006, 0.011]   |0.88      |85,437     |TRUE                  |
|H1      |linear, unweighted                |linu      |0.008    |[0.006, 0.011]   |0.83      |85,437     |TRUE                  |
|H1      |without imputed-score positions   |pois      |0.242    |[0.181, 0.302]   |1.93      |36,453     |TRUE                  |
|H1      |5-hires cell rule                 |pois      |0.240    |[0.170, 0.311]   |1.80      |10,114     |TRUE                  |
|H2      |fractional logit                  |frac      |0.217    |[0.138, 0.296]   |4.87      |104,975    |TRUE                  |
|H2      |linear, weighted                  |lin       |0.049    |[0.031, 0.066]   |4.87      |107,239    |TRUE                  |
|H2      |linear, unweighted                |linu      |0.047    |[0.029, 0.065]   |4.74      |107,239    |TRUE                  |
|H2      |without imputed-score positions   |pois      |0.088    |[0.058, 0.119]   |4.98      |102,794    |TRUE                  |
|H2      |5-hires cell rule                 |pois      |0.091    |[0.065, 0.118]   |5.11      |25,278     |TRUE                  |
|H3      |fractional logit                  |frac      |0.175    |[0.071, 0.280]   |1.27      |11,474     |TRUE                  |
|H3      |linear, weighted                  |lin       |0.003    |[0.001, 0.004]   |0.26      |63,586     |TRUE                  |
|H3      |linear, unweighted                |linu      |0.003    |[0.001, 0.004]   |0.26      |63,586     |TRUE                  |
|H3      |without imputed-score positions   |pois      |0.153    |[0.060, 0.247]   |1.28      |11,027     |TRUE                  |
|H3      |5-hires cell rule                 |pois      |0.120    |[-0.022, 0.262]  |0.92      |3,733      |TRUE                  |
|H4a     |fractional logit                  |frac      |1.849    |[1.129, 2.569]   |29.87     |81,822     |TRUE                  |
|H4a     |linear, weighted                  |lin       |0.290    |[0.202, 0.378]   |29.00     |84,175     |TRUE                  |
|H4a     |linear, unweighted                |linu      |0.308    |[0.213, 0.403]   |30.78     |84,175     |TRUE                  |
|H4a     |narrow REG list                   |pois      |0.399    |[0.271, 0.527]   |28.04     |83,316     |TRUE                  |
|H4a     |5-hires cell rule                 |pois      |0.318    |[-0.002, 0.638]  |21.83     |18,386     |TRUE                  |
|H4b (i) |fractional logit                  |frac      |1.790    |[1.018, 2.562]   |29.99     |68,956     |TRUE                  |
|H4b (i) |linear, weighted                  |lin       |0.293    |[0.187, 0.399]   |29.27     |70,889     |TRUE                  |
|H4b (i) |linear, unweighted                |linu      |0.308    |[0.196, 0.419]   |30.78     |70,889     |TRUE                  |
|H4b (i) |narrow REG list                   |pois      |0.408    |[0.248, 0.568]   |28.24     |70,113     |TRUE                  |
|H4b (i) |5-hires cell rule                 |pois      |0.205    |[-0.154, 0.564]  |13.45     |15,294     |TRUE                  |
|C1 (a)  |fractional logit                  |frac      |0.196    |[0.105, 0.287]   |4.51      |58,590     |TRUE                  |
|C1 (a)  |linear, weighted                  |lin       |0.045    |[0.024, 0.066]   |4.52      |58,698     |TRUE                  |
|C1 (a)  |linear, unweighted                |linu      |0.046    |[0.022, 0.069]   |4.56      |58,698     |TRUE                  |
|C1 (b)  |fractional logit                  |frac      |-0.444   |[-0.612, -0.276] |-1.39     |42,844     |TRUE                  |
|C1 (b)  |linear, weighted                  |lin       |-0.011   |[-0.015, -0.006] |-1.08     |58,698     |TRUE                  |
|C1 (b)  |linear, unweighted                |linu      |-0.010   |[-0.015, -0.006] |-1.02     |58,698     |TRUE                  |
|C1 (a)  |level-specific: executive         |pois      |0.030    |[-0.066, 0.127]  |          |58,660     |TRUE                  |
|C1 (a)  |level-specific: middle_management |pois      |0.104    |[0.037, 0.172]   |          |58,660     |TRUE                  |
|C1 (a)  |level-specific: professional      |pois      |0.061    |[0.022, 0.099]   |          |58,660     |TRUE                  |
|C1 (a)  |level-specific: operational       |pois      |0.098    |[0.047, 0.148]   |          |58,660     |TRUE                  |

Note: Each row re-estimates the decisive term under one core check. pois: Poisson with offset; frac: fractional logit (feglm, quasibinomial logit, weights = denominator; AME in percentage points by prediction); lin and linu: linear model of the share, weighted by the denominator and unweighted (coefficient x 100 = pp). Static: two-way (IJV, domain) clustered intervals; H4 and C1: dyad-clustered. The narrow-list row re-estimates H4 on the domain panel with the 16-code REG domain (reading: after the switch to the broad list the narrow list is the alternative list of core check (c)). Pre-trend rows in tab-s7-event-study.
