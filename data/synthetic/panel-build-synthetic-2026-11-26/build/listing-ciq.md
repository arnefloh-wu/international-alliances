# Capital IQ listing status (synthetic), 2026-12-01

Written by `code/R/03b_listing_ciq.R` from the Capital IQ tables of `code/R/wrds/17_wrds_ciq_listing.R`. Listing status only; no staffing variable read. The rule is a proposal (reviews/gate-6-panel.md), not yet accepted by the PI.

|count                                                                                |  n|
|:------------------------------------------------------------------------------------|--:|
|IJVs (core_main)                                                                     | 12|
|Orbis-sourced IJVs                                                                   | 11|
|of these listed (flag_listed: Orbis status Listed)                                   |  1|
|Capital IQ-sourced IJVs                                                              |  1|
|of these in the Capital IQ listing pull                                              |  1|
|listed, proposed rule (equity security with an active trading item; flag_listed_ciq) |  0|
|listed, alternative reading (company type Public Company; flag_listed_ciq_public)    |  1|
|both readings listed                                                                 |  0|
|proposed rule only                                                                   |  0|
|alternative reading only                                                             |  1|
|ISIN proxy (existing flag_listed of Capital IQ-sourced IJVs)                         |  1|
|ISIN proxy and proposed rule agree                                                   |  0|
|listed under flag_listed_any (Orbis rule plus proposed Capital IQ rule)              |  1|
|listed under the existing flag_listed (all IJVs)                                     |  2|
