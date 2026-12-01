# check_sample_panels.R
# Equality check of a robustness-sample build (02/03 with sample=u10 or
# sample=core) against the v2 main build: the core_main rows of the sample's
# hires, attributes, IJV-year table and seven panels must equal the v2 files
# column by column (same keys, same values), so the sample differs from the main
# build only by its extra IJVs. Reads the files column block by column block and
# writes PASS or FAIL with row and column counts only: no value, no
# tabulation, no model (real_data_lock). The v2 files are read, never written.
#
# Run from the repository root after 03_measures.R sample=<s>:
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/tests/check_sample_panels.R sample=u10
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/tests/check_sample_panels.R sample=core
# Add "synthetic" to run it on the synthetic twin.
# Report: data/interim/panel-sample-equality-check-v2-<sample>-2026-12-01.md
#   (synthetic: the build folder of the synthetic twin).

source("code/R/00_setup.R")
require_pkgs("arrow")
source("code/R/functions/panel_build.R")
ARGS <- panel_args()
if (is.null(ARGS$sample)) stop("name a sample: sample=u10 or sample=core", call. = FALSE)
c0 <- panel_config(ARGS$mode); cs <- panel_config(ARGS$mode, ARGS$sample)
main_ids <- fread(c0$ijv, select = "jv_bvdid", colClasses = "character")$jv_bvdid
pf <- function(cfg, dir, name) file.path(dir, sprintf("panel-%s-%s.parquet", name, cfg$tag))
targets <- list(
  list(label = "hires", dir0 = c0$interim, dir1 = cs$interim, name = "hires", key = c("jv_bvdid", "user_id")),
  list(label = "attributes", dir0 = c0$out, dir1 = cs$out, name = "ijv-attributes", key = "ijv_id"),
  list(label = "IJV-year", dir0 = c0$out, dir1 = cs$out, name = "ijv-year", key = c("ijv_id", "year")),
  list(label = "domain", dir0 = c0$out, dir1 = cs$out, name = "ijv-domain-year", key = c("ijv_id", "domain", "year")),
  list(label = "domain-b", dir0 = c0$out, dir1 = cs$out, name = "ijv-domain-b-year", key = c("ijv_id", "domain", "year")),
  list(label = "level", dir0 = c0$out, dir1 = cs$out, name = "ijv-level-year", key = c("ijv_id", "level", "year")),
  list(label = "level-b", dir0 = c0$out, dir1 = cs$out, name = "ijv-level-b-year", key = c("ijv_id", "level", "year")),
  list(label = "seniority", dir0 = c0$out, dir1 = cs$out, name = "ijv-seniority-year", key = c("ijv_id", "seniority", "year")),
  list(label = "function", dir0 = c0$out, dir1 = cs$out, name = "ijv-function-year", key = c("ijv_id", "fn", "year")),
  list(label = "role50", dir0 = c0$out, dir1 = cs$out, name = "ijv-role50-year", key = c("ijv_id", "role_k50", "year")))
rd <- function(f, cols) as.data.table(arrow::read_parquet(f, col_select = tidyselect::all_of(cols)))
res <- rbindlist(lapply(targets, function(t) {
  f0 <- pf(c0, t$dir0, t$name); f1 <- pf(cs, t$dir1, t$name)
  n0 <- arrow::open_dataset(f0)$schema$names; n1 <- arrow::open_dataset(f1)$schema$names
  k0 <- rd(f0, t$key)[, r0 := .I]; k1 <- rd(f1, t$key)[, r1 := .I]
  k1 <- k1[get(t$key[1]) %chin% main_ids]
  m <- merge(k0, k1, by = t$key)
  keys_ok <- nrow(m) == nrow(k0) && nrow(m) == nrow(k1)
  cols <- setdiff(intersect(n0, n1), t$key)
  bad <- character()
  for (b in split(cols, ceiling(seq_along(cols) / 12L))) {
    x0 <- rd(f0, b); x1 <- rd(f1, b)
    for (v in b) if (!isTRUE(all.equal(x0[[v]][m$r0], x1[[v]][m$r1], check.attributes = FALSE))) bad <- c(bad, v)
    rm(x0, x1); invisible(gc())
  }
  message(sprintf("%s: keys %s, %d of %d columns equal", t$label, if (keys_ok) "match" else "DIFFER", length(cols) - length(bad), length(cols)))
  data.table(file = t$label, rows_v2 = nrow(k0), core_main_rows_sample = nrow(k1), rows_sample = nrow(rd(f1, t$key[1])),
             keys_match = keys_ok, columns_compared = length(cols), columns_differing = paste(bad, collapse = ", "),
             columns_only_in_sample = paste(setdiff(n1, n0), collapse = ", "), columns_only_in_v2 = paste(setdiff(n0, n1), collapse = ", "),
             result = if (keys_ok && !length(bad) && !length(setdiff(n0, n1))) "PASS" else "FAIL")
}))
out <- file.path(cs$interim, sprintf("panel-sample-equality-check-%s-%s.md", cs$tag, if (is.null(cs$run)) "synthetic" else cs$run))
writeLines(c(sprintf("# Robustness sample %s: core_main rows against the v2 main build (%s), %s", ARGS$sample, ARGS$mode, format(Sys.Date())), "",
  "Written by `code/R/tests/check_sample_panels.R`. Row and column counts and equality only; no value is shown, nothing is tabulated or estimated.", "",
  sprintf("Result: %d of %d files PASS.", res[result == "PASS", .N], nrow(res)), "",
  knitr::kable(res, format = "pipe", format.args = list(big.mark = ","))), out)
message(sprintf("%d of %d files PASS; report %s", res[result == "PASS", .N], nrow(res), out))
