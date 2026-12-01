# 03b_listing_ciq.R
# Stage 6 (/panel-build), add-on to step 2: Capital IQ listing status of the
# Capital IQ-sourced IJVs of core_main (robustness 13d), as a separate table that
# stage 7 joins to the v2 panels on ijv_id. The v2 panels are read, never written.
#
# Rule (proposed on 2026-12-01 in reviews/gate-6-panel.md, section "Rebuild under
# pap-v1.1"; not yet accepted by the PI): mirrors the Orbis rule for Orbis-sourced
# IJVs (status "Listed", not "Delisted"). A Capital IQ-sourced IJV is listed if its
# Capital IQ company has a security of the group Equity with a trading item whose
# status is Active (flag_listed_ciq). Alternative reading, a column for a count only:
# company type "Public Company" (flag_listed_ciq_public). flag_listed_any combines
# the Orbis rule (Orbis-sourced IJVs, the existing flag_listed) with flag_listed_ciq
# (Capital IQ-sourced IJVs); the existing flag_listed (ISIN proxy for Capital IQ-sourced
# IJVs, gate 6 reading 9) is kept unchanged in the panels and copied here for reference.
# Helper: ciq_listing() in code/R/functions/panel_ijv.R. Inputs: the tables of
# code/R/wrds/17_wrds_ciq_listing.R (panel_config()$ciq_*).
#
# Outputs:
#   data/processed/ijv-listing-ciq-v1.parquet   one row per IJV of core_main (gitignored):
#     ijv_id, source, flag_listed, ciq_in_pull, flag_listed_ciq, flag_listed_ciq_public, flag_listed_any
#   data/interim/listing-ciq-v1-2026-12-01.md   pooled counts only
# The robustness-sample builds (03_measures.R sample=u10 / sample=core) carry the same
# columns in their attributes table and need no run of this script.
#
# Run from the repository root after 03_measures.R:
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/03b_listing_ciq.R            # real (v2 attributes)
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/03b_listing_ciq.R synthetic  # simulated twin

source("code/R/00_setup.R")
require_pkgs("arrow")
source("code/R/functions/panel_build.R")
source("code/R/functions/panel_ijv.R")
MODE <- panel_args()$mode
cfg <- panel_config(MODE)
f_attr <- file.path(cfg$out, sprintf("panel-ijv-attributes-%s.parquet", cfg$tag))
A <- as.data.table(arrow::read_parquet(f_attr, col_select = c("ijv_id", "source", "flag_listed")))
lst <- ciq_listing(A, arrow::read_parquet(cfg$ciq_company), arrow::read_parquet(cfg$ciq_sec), arrow::read_parquet(cfg$ciq_ti), readRDS(cfg$ciq_ref))
out <- merge(A, lst, by = "ijv_id", all.x = TRUE, sort = FALSE)
out[, flag_listed_any := listed_any(source, flag_listed, flag_listed_ciq)]
stopifnot(nrow(out) == nrow(A), !anyDuplicated(out$ijv_id))
setcolorder(out, c("ijv_id", "source", "flag_listed", "ciq_in_pull", "flag_listed_ciq", "flag_listed_ciq_public", "flag_listed_any"))
setkey(out, ijv_id)
arrow::write_parquet(out, cfg$listing)

# Pooled counts (listing status only; no staffing variable is read).
cq <- out[source == "ciq"]
cnt <- data.table(
  count = c("IJVs (core_main)", "Orbis-sourced IJVs", "of these listed (flag_listed: Orbis status Listed)",
            "Capital IQ-sourced IJVs", "of these in the Capital IQ listing pull",
            "listed, proposed rule (equity security with an active trading item; flag_listed_ciq)",
            "listed, alternative reading (company type Public Company; flag_listed_ciq_public)",
            "both readings listed", "proposed rule only", "alternative reading only",
            "ISIN proxy (existing flag_listed of Capital IQ-sourced IJVs)", "ISIN proxy and proposed rule agree",
            "listed under flag_listed_any (Orbis rule plus proposed Capital IQ rule)", "listed under the existing flag_listed (all IJVs)"),
  n = c(nrow(out), out[source == "orbis", .N], out[source == "orbis", sum(flag_listed)],
        nrow(cq), cq[, sum(ciq_in_pull %in% 1L)], cq[, sum(flag_listed_ciq, na.rm = TRUE)], cq[, sum(flag_listed_ciq_public, na.rm = TRUE)],
        cq[, sum(flag_listed_ciq %in% 1L & flag_listed_ciq_public %in% 1L)], cq[, sum(flag_listed_ciq %in% 1L & flag_listed_ciq_public %in% 0L)],
        cq[, sum(flag_listed_ciq %in% 0L & flag_listed_ciq_public %in% 1L)], cq[, sum(flag_listed)], cq[, sum(flag_listed == flag_listed_ciq, na.rm = TRUE)],
        out[, sum(flag_listed_any, na.rm = TRUE)], out[, sum(flag_listed)]))
writeLines(c(sprintf("# Capital IQ listing status (%s), %s", MODE, format(Sys.Date())), "",
  "Written by `code/R/03b_listing_ciq.R` from the Capital IQ tables of `code/R/wrds/17_wrds_ciq_listing.R`. Listing status only; no staffing variable read. The rule is a proposal (reviews/gate-6-panel.md), not yet accepted by the PI.", "",
  knitr::kable(cnt, format = "pipe", format.args = list(big.mark = ","))), cfg$listing_summary)
message(sprintf("listing table %s: %d IJVs; Capital IQ-sourced %d, listed (proposed rule) %d, Public Company %d",
                cfg$listing, nrow(out), nrow(cq), cq[, sum(flag_listed_ciq, na.rm = TRUE)], cq[, sum(flag_listed_ciq_public, na.rm = TRUE)]))
