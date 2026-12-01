# 13_results_dashboard.R
# Interactive HTML dashboard of the stage 7 results (skill /results-visualizer,
# .claude/skills/results-visualizer/SKILL.md). Reads the result files that
# 04_estimate.R and 05_robustness.R write, keeps model-level estimates only (no
# cell-, IJV- or person-level rows, no ids, no Revelio labels), and fills
# code/dashboard/results-dashboard-template.html with them. Verdicts, Holm
# p-values and the causal-language flag are copied from final.rds, never
# recomputed. For the real results the baseline rows are checked against
# manuscript/tables/tab-s7-confirmatory.md before the file is written.
#
# Input:  data/interim/stage7/{final,shock,c1,rob-all,rob-placebo}.rds
#         (synthetic: data/interim/stage7-synthetic-<effect|null>/)
# Output: code/dashboard/results-dashboard-<world>.html (gitignored: it carries
#         results; share only on the PI's instruction)
# Run:    "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/13_results_dashboard.R [real | synthetic effect | synthetic null]

source("code/R/00_setup.R")
require_pkgs(c("data.table", "jsonlite"))
args <- commandArgs(trailingOnly = TRUE)
WORLD <- if ("synthetic" %in% args) paste0("synthetic-", if ("null" %in% args) "null" else "effect") else "real"
d_in <- if (WORLD == "real") file.path(paths$interim, "stage7") else file.path(paths$interim, paste0("stage7-", WORLD))
f_tpl <- "code/dashboard/results-dashboard-template.html"
f_out <- file.path("code/dashboard", sprintf("results-dashboard-%s.html", WORLD))
stopifnot(dir.exists(d_in), file.exists(f_tpl))
rd <- function(f) readRDS(file.path(d_in, f))

fin <- rd("final.rds"); sh <- rd("shock.rds"); c1 <- rd("c1.rds"); rob <- rd("rob-all.rds"); pl <- rd("rob-placebo.rds")

# ---- Results: baseline rows (final.rds) and the robustness set (rob-all.rds) ----
base <- rbindlist(fin$b, fill = TRUE)
res <- rbindlist(list(base, rob), fill = TRUE)
res[, basis := vcov_main]
# Baseline rows carry intervals only per basis; take the one the plan reports (vcov_main).
for (b in c("twoway", "ijv", "dyad", "dyad_all")) {
  lo <- paste0("ci_low_", b); hi <- paste0("ci_high_", b); p1 <- paste0("p1_", b)
  if (!"ci_low" %in% names(res)) res[, `:=`(ci_low = NA_real_, ci_high = NA_real_, p_main = NA_real_)]
  if (all(c(lo, hi) %in% names(res))) res[is.na(ci_low) & basis == b, `:=`(ci_low = get(lo), ci_high = get(hi))]
  if (p1 %in% names(res)) res[is.na(p_main) & basis == b, p_main := get(p1)]
}
# Term labels of the confirmatory table, so the overview names terms as the manuscript does.
f_conf <- file.path(paths$tables, "tab-s7-confirmatory.md")
conf <- NULL
if (WORLD == "real" && file.exists(f_conf)) {
  L <- grep("^\\|", readLines(f_conf, encoding = "UTF-8"), value = TRUE)
  cells <- lapply(strsplit(L, "\\|"), function(x) trimws(x[-1]))
  hdr <- cells[[1]]; body <- cells[-(1:2)]
  conf <- rbindlist(lapply(body, function(x) as.list(setNames(x[seq_along(hdr)], hdr))))
  # The table prints C1 in one row, "(a) <est> [ci]; (b) <est> [ci]"; split it into the two parts.
  split_part <- function(x, p) trimws(sub(sprintf(".*\\(%s\\) ([^;]*).*", p), "\\1", x))
  c1row <- conf[Test == "C1"]
  if (nrow(c1row)) conf <- rbind(conf[Test != "C1"],
    copy(c1row)[, `:=`(Test = "C1 (a)", Estimate = split_part(Estimate, "a"), Term = split_part(Term, "a"))],
    copy(c1row)[, `:=`(Test = "C1 (b)", Estimate = split_part(Estimate, "b"), Term = split_part(Term, "b"))])
  res <- merge(res, conf[, .(id = Test, term_label = Term)], by = "id", all.x = TRUE, sort = FALSE)
  res[variant != "baseline", term_label := NA_character_]
}
keep <- c("id", "item", "variant", "estimator", "term", "term_label", "decisive_term", "estimate", "ci_low", "ci_high", "basis",
          "p_main", "pct", "pct_low", "pct_high", "pp", "pp_low", "pp_high", "cells_used", "ijvs", "clusters_dyad", "same_sign", "note")
res <- res[, intersect(keep, names(res)), with = FALSE]
# Disclosure guard: model-level columns only.
stopifnot(!any(grepl("user|position|bvdid|rcid|ijv_id|name", names(res))))

# Check against the confirmatory table (real results only): estimate and interval as printed.
if (!is.null(conf)) {
  b <- res[variant == "baseline"]
  b[, printed := sprintf("%.3f [%.3f, %.3f]", estimate, ci_low, ci_high)]
  chk <- merge(b[, .(id, printed)], conf[, .(id = Test, table = Estimate)], by = "id")
  bad <- chk[printed != table]
  if (nrow(bad)) { print(bad); stop("baseline rows differ from tab-s7-confirmatory.md", call. = FALSE) }
  message(sprintf("OK   baseline estimates and intervals of %d tests match tab-s7-confirmatory.md", nrow(chk)))
}

# ---- Family, verdicts, pre-trends, event studies, HonestDiD, placebo ----
fam <- as.data.table(fin$family)
es <- c(sh$es, c1$es)
ev <- rbindlist(lapply(names(es), function(t) {
  x <- copy(as.data.table(es[[t]]$coef_pool))[, `:=`(test = t, kind = "pool")]
  # The stage 7 table reports separate leads for C1; for H4 the display rule pools them.
  if (startsWith(t, "C1") && !is.null(es[[t]]$coef_sep)) {
    s <- copy(as.data.table(es[[t]]$coef_sep))[grepl("201[0-2]$", term)][, `:=`(test = t, kind = "sep")]
    x <- rbind(x, s, fill = TRUE)
  }
  x[, .(test, kind, term, estimate, ci_low, ci_high)]
}))
pre <- rbindlist(lapply(names(es), function(t) data.table(test = t, lead_est = es[[t]]$lead_est,
                                                         pooled_p = es[[t]]$lead_p2_boot, pass = isTRUE(es[[t]]$pretrend_pass))))
hon <- if (!is.null(sh$honest$rm)) as.data.table(sh$honest$rm)[, .(Mbar, lb, ub)] else data.table()
plc <- as.data.table(pl$res)
# Domains are SOC minor-group codes (public) and REG_B; anything else would be a label and stops the run.
stopifnot(all(grepl("^[0-9]{2}-[0-9]$|^REG", plc$domain)))
plc <- plc[, .(code = domain, estimate, events, reg, rank_desc)]

git_head <- tryCatch(system("git rev-parse --short HEAD", intern = TRUE), error = function(e) "unknown")
gate7 <- sub("^Status:\\s*", "", grep("^Status:", readLines("reviews/gate-7-results.md"), value = TRUE)[1])
meta <- list(world = WORLD, built = format(Sys.time(), "%Y-%m-%d %H:%M"), plan = "pap-v1.1", commit = git_head,
             gate7 = gate7, causal_h4 = isTRUE(fin$causal_h4a), verdicts = as.list(fin$verdict), reg_rank = pl$reg_rank)

feed <- list(meta = meta, results = res, family = fam, events = ev, pretrend = pre, honest = hon, placebo = plc)
json <- jsonlite::toJSON(feed, dataframe = "rows", na = "null", digits = NA, auto_unbox = TRUE)
stopifnot(!grepl("</script", json, fixed = TRUE))
tpl <- readLines(f_tpl, encoding = "UTF-8", warn = FALSE)
stopifnot(sum(grepl("__DASH_DATA__", tpl, fixed = TRUE)) == 1L)
tpl <- sub("__DASH_DATA__", gsub("\\", "\\\\", json, fixed = TRUE), tpl, fixed = TRUE)
con <- file(f_out, open = "w", encoding = "UTF-8"); writeLines(tpl, con); close(con)
message(sprintf("dashboard written: %s (%d result rows, %d event-study terms, %d placebo domains, world %s)",
                f_out, nrow(res), nrow(ev), nrow(plc), WORLD))
