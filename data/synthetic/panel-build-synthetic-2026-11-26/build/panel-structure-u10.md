# Panel structure (synthetic, robustness sample u10), 2026-12-01

Written by `code/R/03_measures.R`. Structural counts only: denominators, cells, flags and the pooled share of each origin class over all hires of 2010 to 2025. Nothing is broken down by exposure, host-country parent, score, domain, level or year (real_data_lock; plan A5).

## IJVs

| core_main| with_hire_main| parent_in_revelio| all_parents_in_revelio| host_parent| host_parent_in_revelio| h3_sample| strategic| flag_jv_in_parent_family| flag_shared_family_entity| flag_listed| listed_orbis| listed_ciq_isin| flag_pre_formation_10y| flag_holding_vehicle| flag_size_mismatch| usable_30| owner_level| formed_pre2016| formed_from2021|
|---------:|--------------:|-----------------:|----------------------:|-----------:|----------------------:|---------:|---------:|------------------------:|-------------------------:|-----------:|------------:|---------------:|----------------------:|--------------------:|------------------:|---------:|-----------:|--------------:|---------------:|
|        15|             15|                15|                     14|          12|                     12|        12|        15|                        1|                         1|           3|            1|               2|                      0|                    0|                  0|        12|           2|             15|               0|

## Robustness sample u10: parts and coverage of the IJV-level inputs

Extra IJVs outside an input have that input's variables missing (see the sample-construction log, part 7 Inputs).

|sample_part | ijvs| with_hire_main| orbis_sourced| ciq_sourced| s13_coded| exposed| exposed_pairs| s13_control| control_linked| with_headcount| rd_all_parents_looked_up| ciq_in_listing_pull| flag_listed| flag_listed_ciq| flag_listed_ciq_public| flag_listed_any| flag_listed_any_missing|
|:-----------|----:|--------------:|-------------:|-----------:|---------:|-------:|-------------:|-----------:|--------------:|--------------:|------------------------:|-------------------:|-----------:|---------------:|----------------------:|---------------:|-----------------------:|
|core_main   |   12|             12|            11|           1|        12|       4|             3|           3|              1|              6|                       12|                   1|           2|               0|                      1|               1|                       0|
|u10_extra   |    3|              3|             2|           1|         3|       1|             1|           2|              0|              0|                        0|                   0|           1|               0|                      0|               0|                       1|

## S13 exposure and controls (ownership data only)

| exposed| exposed_pairs| exposed_parent_in_revelio| exposed_h3| frame_controls| controls_no_foreign_direct| owner_link_dropped| controls| controls_parent_in_revelio| control_dyads| third_country| gb_ie| uk_hosted_exposed| control_linked| stake_exactly_50| stake_below_50| exposed_no_ie| exposed_guo| exposed_formed_from2021| exposed_owner_level| controls_owner_level|
|-------:|-------------:|-------------------------:|----------:|--------------:|--------------------------:|------------------:|--------:|--------------------------:|-------------:|-------------:|-----:|-----------------:|--------------:|----------------:|--------------:|-------------:|-----------:|-----------------------:|-------------------:|--------------------:|
|       5|             3|                         5|          3|              6|                          2|                  1|        5|                          5|             4|             1|     1|                 4|              1|                2|              1|             4|           5|                       0|                   0|                    1|

## Panels (main period 2010 to 2025 unless stated)

|panel              |grain     | rows_all_years| ijvs_all_years| rows_main| ijvs_main| values_main| years_main| cells_emp5| ijvs_emp5| cells_hires5| ijvs_hires5| cells_emp3| cells_emp10| cells_emp5_obs1| cells_emp5_geo1| cells_emp5_local1| hires_main| hires_emp5|
|:------------------|:---------|--------------:|--------------:|---------:|---------:|-----------:|----------:|----------:|---------:|------------:|-----------:|----------:|-----------:|---------------:|---------------:|-----------------:|----------:|----------:|
|ijv-domain-year    |domain    |          1,557|             15|     1,400|        15|           8|         16|        185|        12|            0|           0|        494|           5|              71|              69|                53|        474|        135|
|ijv-domain-b-year  |domain    |          1,522|             15|     1,368|        15|           8|         16|        188|        12|            0|           0|        487|           5|              73|              70|                52|        474|        142|
|ijv-level-year     |level     |            891|             15|       783|        15|           4|         16|        328|        13|            1|           1|        466|          56|             143|             141|               104|        475|        310|
|ijv-level-b-year   |level     |            826|             15|       732|        15|           4|         16|        314|        13|            2|           2|        453|          89|             152|             151|               109|        475|        330|
|ijv-seniority-year |seniority |          1,308|             15|     1,170|        15|           7|         16|        239|        13|            0|           0|        546|           5|              84|              84|                59|        475|        161|
|ijv-function-year  |fn        |          1,162|             15|     1,033|        15|           5|         16|        247|        12|            0|           0|        496|          29|             107|             104|                77|        476|        228|
|ijv-role50-year    |role_k50  |          1,034|             15|       914|        15|           5|         16|        295|        12|            1|           1|        521|          17|             119|             117|                87|        476|        240|

## Estimation samples: structure only (main period, at least 5 employees unless stated)

|panel    |sample                                                                                    | cells| ijvs| ijv_years| exposed_ijvs| exposed_pairs| control_ijvs| control_dyads|note      | control_linked_ijvs|
|:--------|:-----------------------------------------------------------------------------------------|-----:|----:|---------:|------------:|-------------:|------------:|-------------:|:---------|-------------------:|
|domain   |H1: parent in Revelio, n_obs >= 1                                                         |    71|   11|        61|           NA|            NA|           NA|            NA|NA        |                  NA|
|domain   |H2: core_main, n_geo >= 1                                                                 |    69|   11|        61|           NA|            NA|           NA|            NA|NA        |                  NA|
|domain   |H3: parent in Revelio, n_local >= 1 (host-country parent or not)                          |    53|   11|        49|           NA|            NA|           NA|            NA|NA        |                  NA|
|domain   |H1, 5-hires rule: parent in Revelio, n_hires >= 5, n_obs >= 1                             |     0|    0|         0|           NA|            NA|           NA|            NA|NA        |                  NA|
|domain_b |H4: S13 sample, parent in Revelio, n_hires >= 1                                           |    52|    7|        45|            4|             3|            3|             3|NA        |                  NA|
|domain_b |H4: exposed REG_B cells in 2013-2015 and from 2021 (IJVs in both periods; pairs in extra) |     0|    0|         0|            0|             0|           NA|            NA|NA        |                  NA|
|domain_b |H4 lead-pooling rule: exposed REG_B cells with n_hires >= 1 in 2010 / 2011 / 2012         |     0|    0|         0|           NA|            NA|           NA|            NA|0 / 0 / 0 |                  NA|
|level    |C1: S13 sample, parent in Revelio, n_hires >= 1                                           |   111|    8|        79|            4|             3|            4|             3|NA        |                   1|
|level    |H1 levels: parent in Revelio, n_obs >= 1                                                  |   143|   12|       113|           NA|            NA|           NA|            NA|NA        |                  NA|

## Hires of 2010 to 2025: pooled origin classes (primary window, three years)

|cat_w3       |   N|  share|
|:------------|---:|------:|
|local_parent |  32| 0.0672|
|intl_parent  |  20| 0.0420|
|parent_na    |   2| 0.0042|
|local_indep  | 158| 0.3319|
|intl_indep   |  82| 0.1723|
|indep_na     |  11| 0.0231|
|not_obs      | 171| 0.3592|

## Hires of 2010 to 2025: pooled rates

| hires| not_obs| entrant| unknown| obs_unmapped| lookup| no_domain| no_level| imputed|
|-----:|-------:|-------:|-------:|------------:|------:|---------:|--------:|-------:|
|   476|  0.3592|  0.1029|  0.2563|       0.2164| 0.0042|    0.0042|   0.0021|  0.0189|

## Coverage ratio (IJV-years 2015 to 2025)

| ijv_years_2015_2025| with_ratio| ijvs_with_ratio| median_ratio|
|-------------------:|----------:|---------------:|------------:|
|                 165|         60|               6|         0.32|
