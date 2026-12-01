**Core checks (part B, section 3)**

|Test    |Variant                           |Estimator |Estimate |95% CI          |AME or pp |Cells used |Same sign as baseline |
|:-------|:---------------------------------|:---------|:--------|:---------------|:---------|:----------|:---------------------|
|H1      |fractional logit                  |frac      |0.119    |[0.049, 0.190]  |0.77      |39,162     |TRUE                  |
|H1      |linear, weighted                  |lin       |0.004    |[0.002, 0.006]  |0.39      |85,437     |TRUE                  |
|H1      |linear, unweighted                |linu      |0.004    |[0.002, 0.006]  |0.40      |85,437     |TRUE                  |
|H1      |without imputed-score positions   |pois      |0.107    |[0.043, 0.171]  |0.78      |37,412     |TRUE                  |
|H1      |5-hires cell rule                 |pois      |0.100    |[0.023, 0.177]  |0.68      |10,311     |TRUE                  |
|H2      |fractional logit                  |frac      |0.094    |[0.016, 0.171]  |2.13      |105,015    |TRUE                  |
|H2      |linear, weighted                  |lin       |0.021    |[0.004, 0.039]  |2.12      |107,239    |TRUE                  |
|H2      |linear, unweighted                |linu      |0.020    |[0.002, 0.039]  |2.03      |107,239    |TRUE                  |
|H2      |without imputed-score positions   |pois      |0.039    |[0.007, 0.070]  |2.12      |102,899    |TRUE                  |
|H2      |5-hires cell rule                 |pois      |0.039    |[0.011, 0.066]  |2.10      |25,275     |TRUE                  |
|H3      |fractional logit                  |frac      |0.037    |[-0.101, 0.175] |0.26      |11,071     |TRUE                  |
|H3      |linear, weighted                  |lin       |0.001    |[-0.002, 0.003] |0.06      |63,606     |TRUE                  |
|H3      |linear, unweighted                |linu      |0.000    |[-0.002, 0.003] |0.04      |63,606     |TRUE                  |
|H3      |without imputed-score positions   |pois      |0.031    |[-0.091, 0.152] |0.24      |10,574     |TRUE                  |
|H3      |5-hires cell rule                 |pois      |0.091    |[-0.087, 0.268] |0.67      |3,543      |TRUE                  |
|H4a     |fractional logit                  |frac      |0.389    |[-0.034, 0.812] |8.32      |81,938     |TRUE                  |
|H4a     |linear, weighted                  |lin       |0.081    |[-0.006, 0.168] |8.09      |84,175     |TRUE                  |
|H4a     |linear, unweighted                |linu      |0.087    |[-0.027, 0.200] |8.66      |84,175     |TRUE                  |
|H4a     |narrow REG list                   |pois      |0.141    |[-0.013, 0.294] |7.73      |83,411     |TRUE                  |
|H4a     |5-hires cell rule                 |pois      |0.158    |[-0.136, 0.452] |8.57      |18,384     |TRUE                  |
|H4b (i) |fractional logit                  |frac      |0.352    |[-0.148, 0.851] |7.50      |69,083     |TRUE                  |
|H4b (i) |linear, weighted                  |lin       |0.068    |[-0.043, 0.180] |6.83      |70,889     |TRUE                  |
|H4b (i) |linear, unweighted                |linu      |0.070    |[-0.069, 0.209] |7.02      |70,889     |TRUE                  |
|H4b (i) |narrow REG list                   |pois      |0.116    |[-0.095, 0.326] |6.07      |70,211     |TRUE                  |
|H4b (i) |5-hires cell rule                 |pois      |-0.077   |[-0.440, 0.286] |-3.37     |15,286     |FALSE                 |
|C1 (a)  |fractional logit                  |frac      |-0.004   |[-0.087, 0.079] |-0.10     |58,622     |TRUE                  |
|C1 (a)  |linear, weighted                  |lin       |-0.001   |[-0.021, 0.019] |-0.10     |58,691     |TRUE                  |
|C1 (a)  |linear, unweighted                |linu      |-0.004   |[-0.028, 0.020] |-0.42     |58,691     |TRUE                  |
|C1 (b)  |fractional logit                  |frac      |-0.013   |[-0.173, 0.146] |-0.05     |41,141     |TRUE                  |
|C1 (b)  |linear, weighted                  |lin       |-0.000   |[-0.005, 0.004] |-0.04     |58,691     |TRUE                  |
|C1 (b)  |linear, unweighted                |linu      |0.002    |[-0.004, 0.009] |0.25      |58,691     |FALSE                 |
|C1 (a)  |level-specific: executive         |pois      |0.033    |[-0.074, 0.140] |          |58,663     |TRUE                  |
|C1 (a)  |level-specific: middle_management |pois      |-0.010   |[-0.075, 0.054] |          |58,663     |FALSE                 |
|C1 (a)  |level-specific: professional      |pois      |-0.034   |[-0.077, 0.009] |          |58,663     |FALSE                 |
|C1 (a)  |level-specific: operational       |pois      |0.030    |[-0.015, 0.074] |          |58,663     |TRUE                  |

Note: Each row re-estimates the decisive term under one core check. pois: Poisson with offset; frac: fractional logit (feglm, quasibinomial logit, weights = denominator; AME in percentage points by prediction); lin and linu: linear model of the share, weighted by the denominator and unweighted (coefficient x 100 = pp). Static: two-way (IJV, domain) clustered intervals; H4 and C1: dyad-clustered. The narrow-list row re-estimates H4 on the domain panel with the 16-code REG domain (reading: after the switch to the broad list the narrow list is the alternative list of core check (c)). Pre-trend rows in tab-s7-event-study.
