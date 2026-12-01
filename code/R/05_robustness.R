# 05_robustness.R
# Stage 7, robustness set of the pre-analysis plan pap-v1.0 / pap-v1.1
# (reviews/gate-5-pre-analysis-plan.md, part B, section 5, items 1 to 19, in the
# plan's numbering), plus the checks named in the hypothesis blocks (H4a GB-IE
# and linked-status splits, C1 checks) and the secondary moderation form of H4.
# Robustness results cannot raise a classification; only the core checks of
# section 3 (computed in 04_estimate.R) can lower one. Every row here is reported
# whatever its result.
#
# Superseded content: the earlier skeleton of this file (event study, sunab,
# fractional logit on cross-partner outcomes, ownership-adjusted dominance) was
# written for the draft hypotheses; it was replaced on 2026-12-01. Staggered
# estimators and ownership-adjusted dominance are "not carried forward" by the
# plan (part B, section 5, last paragraph).
#
# Needs the outputs of 04_estimate.R (baseline rows for items 1 to 3 and the sign
# references). Pending samples (code paths ready; they read the files if present):
#   13b core:        data/processed/panel-ijv-{domain,domain-b,level}-year-v2-core.parquet and
#                    panel-ijv-attributes-v2-core.parquet (combined: core_main plus the extra IJVs)
#   13e threshold 10: the same with -v2-u10
#   13d Capital IQ:  data/processed/ijv-listing-ciq-v1.parquet (code/R/03b_listing_ciq.R; flag_listed_any;
#                    the Capital IQ listing rule is a proposal not yet accepted by the PI)
# Run one pending part: Rscript code/R/05_robustness.R real p13b tables (or p13e, p13d).
#
# Run from the repository root after 04_estimate.R:
#   Rscript code/R/05_robustness.R synthetic [effect|null] [steps]
#   Rscript code/R/05_robustness.R real [steps]
# Steps: static shock c1 placebo pending bands tables (default: all). "bands" is the
# stake-band reporting rule of part C, section 2, for C1. Each step saves
# <rds>/rob-<step>.rds. Real run times: static about 8 min, shock about 9 min, c1
# about 4 min, placebo about 3 min (12 workers), pending and tables under 1 min.

source("code/R/00_setup.R")
source("code/R/functions/estimation.R")
require_pkgs(c("arrow", "fixest", "modelsummary", "ggplot2", "parallel"))
ctx <- stage7_setup(commandArgs(trailingOnly = TRUE))
if (!ctx$syn) {
  st <- grep("^Status:", readLines("reviews/gate-6-panel.md"), value = TRUE)[1]
  if (!grepl("^Status:\\s*APPROVED", st)) stop("real_data_lock: gate 6 is not approved (", st, ")", call. = FALSE)
}
STEPS <- c("static", "shock", "c1", "placebo", "pending", "p13b", "p13e", "p13d", "bands", "tables")
steps <- if (length(ctx$steps)) intersect(STEPS, ctx$steps) else STEPS
S <- base_specs()

#' Columns derived for items 10 and 16 and the placebo onset (15e).
derive <- function(D) {
  for (k in intersect(names(D), c("dom", "domb", "lev", "levb", "sen"))) {
    d <- D[[k]]
    d[, `:=`(n_local_ent = n_local + n_entrant_local, n_geo_ent = n_geo + n_entrant_local + n_entrant_intl, post13 = as.integer(year >= 2013L))]
    for (w in c("", "_e1", "_e5")) {
      u <- d[[paste0("n_unknown", w)]]
      set(d, j = paste0("n_obs_unk", w), value = d$n_obs + u); set(d, j = paste0("n_parent_unk", w), value = d$n_parent + u)
      set(d, j = paste0("n_local_unk", w), value = d$n_local + u); set(d, j = paste0("n_local_parent_unk", w), value = d$n_local_parent + u)
    }
    D[[k]] <- d
  }
  invisible(D)
}
OWNER_SAMPLE <- "parent_in_revelio == 1 & !is.na(exposed_guo) & (s13_sample == 1 | s13_owner_link_dropped == 1) & !(exposed == 1 & exposed_guo == 0)"

for (world in ctx$worlds) {
  dirs <- ctx$dirs(world); invisible(lapply(dirs, dir.create, recursive = TRUE, showWarnings = FALSE))
  rds <- function(n) file.path(dirs$rds, paste0(n, ".rds"))
  ROB <- list()
  add <- function(item, label, h, mods = list(), est = "pois", terms = NULL, D) {
    spec <- S[[h]]; mods$variant <- label
    if (spec$type %in% c("shock", "level") && est == "pois" && is.null(mods$boot)) mods$boot <- ctx$B_boot_rob
    set.seed(ctx$seed)
    r <- tryCatch(run_spec(spec, D, mods, est, terms = terms),
                  error = function(e) data.table(id = spec$id, variant = label, estimator = est, note = paste("error:", conditionMessage(e))))
    r[, item := item]
    ROB[[length(ROB) + 1L]] <<- r
    invisible(r)
  }
  na_rows <- function(item, label, tests, note) {
    ROB[[length(ROB) + 1L]] <<- data.table(id = tests, variant = label, estimator = "pois", item = item, note = note)
  }
  say("=== world: %s; steps: %s", world, paste(steps, collapse = " "))

  # ---------------------------------------------------------------- static (H1, H2, H3)
  if ("static" %in% steps) {
    D <- derive(ctx$load(world, c("dom", "fn", "r50")))
    ST <- c("H1", "H2", "H3")
    for (h in ST) {
      say("robustness static %s", h)
      add("4", "5-hires cell rule", h, list(cell = "cell_hires5"), D = D)
      add("4", "3-employee cell rule", h, list(cell = "cell_emp3"), D = D)
      add("4", "10-employee cell rule", h, list(cell = "cell_emp10"), D = D)
      add("5", "grain: role_k50 (50 groups)", h, list(panel = "r50"), D = D)
      add("5", "grain: Revelio role_k10 functions (forced deviation for the nine functions)", h, list(panel = "fn"), D = D)
      add("6", "scores: broad element sets", h, list(scores = list(cd = "coord_dependence_broad", le = "local_embeddedness_broad")), D = D)
      add("6", "scores: level scale (appendix check)", h, list(scores = list(cd = "coord_dependence_lv", le = "local_embeddedness_lv")), D = D)
      add("6", "scores: outside raters, role_k50 grain (1-5 scale)", h, list(panel = "r50", scores = list(cd = "coord_dependence_rater", le = "local_embeddedness_rater")), D = D)
      add("7", "imputed-score positions dropped", h, list(suffix = "_xi", cell = "xi", filter = "score_imputed_domain == 0"), D = D)
      add("7", "lookup-coded positions dropped", h, list(suffix = "_xl", cell = "xl"), D = D)
      add("8", "domain mean job_zone added", h, list(extra = list(JZ = "job_zone"), rhs = c(S[[h]]$rhs, "JZ")), D = D)
      add("11", "831 IJVs filed in a parent's Revelio family dropped", h, list(filter = "flag_jv_in_parent_family == 0"), D = D)
      add("12", "full period (formation year to 2025)", h, list(period = "full"), D = D)
      add("12", "share of unmapped prior employers as control", h, list(extra = list(UNM = "share_unmapped"), rhs = c(S[[h]]$rhs, "UNM")), D = D)
      if (h != "H2") add("13a", "all parents in Revelio", h, list(filter = "all_parents_in_revelio == 1"), D = D)
      add("13b", "strategic subset", h, list(filter = "strategic == 1"), D = D)
      add("13d", "listed IJVs dropped (Orbis listing status)", h, list(filter = "flag_listed == 0"), D = D)
      add("13e", "usability threshold 30 employees", h, list(filter = "usable_30 == 1"), D = D)
      add("14", "coverage ratio as control, 2015 on (absorbed by IJV x year effects: sample restriction only)", h,
          list(filter = c("year >= 2015", "!is.na(coverage_ratio)"), extra = list(COV = "coverage_ratio"), rhs = c(S[[h]]$rhs, "COV")), D = D)
      add("17", "origin window 1 year", h, list(suffix = "_ow1"), D = D)
      add("17", "origin window 5 years", h, list(suffix = "_ow5"), D = D)
    }
    add("10", "entrants counted as local or international by place of education", "H2", list(y = "n_local_ent", den = "n_geo_ent"), D = D)
    add("13c", "local parent-origin from the host-country parent's group only", "H3", list(y = "n_local_parent_hcp"), D = D)
    add("13d", "host-country parent on the ultimate owner's country (Orbis-sourced IJVs)", "H3", list(hp = "host_parent_guo", filter = "!is.na(host_parent_guo)"), D = D)
    add("15g", "without exposed IJV-years from 2016 on", "H2", list(filter = "!(exposed %in% 1L & year >= 2016L)"), D = D)
    # 16: unobserved histories as an outcome (selection check) and bounds; 10: bounds with entrant windows 1 and 5
    add("16", "history not observed (n_not_obs / n_hires) on the scores, H1 sample", "H1", list(y = "n_not_obs", den = "n_hires"), terms = c("CD", "LE"), D = D)
    add("16", "history not observed (n_not_obs / n_hires) on the scores, all of core_main", "H2", list(y = "n_not_obs", den = "n_hires"), terms = c("LE", "CD"), D = D)
    for (w in c("", "_e1", "_e5")) {
      lab <- c(base = "entrant window 3 years", "_e1" = "entrant window 1 year", "_e5" = "entrant window 5 years")[[if (w == "") "base" else w]]
      it <- if (w == "") "16" else "10"
      add(it, paste0("bound, unknown histories counted as independent (", lab, ")"), "H1", list(den = paste0("n_obs_unk", w)), D = D)
      add(it, paste0("bound, unknown histories counted as parent-origin (", lab, ")"), "H1", list(y = paste0("n_parent_unk", w), den = paste0("n_obs_unk", w)), D = D)
      add(it, paste0("bound, unknown histories counted as local independent (", lab, ")"), "H3", list(den = paste0("n_local_unk", w)), D = D)
      add(it, paste0("bound, unknown histories counted as local parent-origin (", lab, ")"), "H3", list(y = paste0("n_local_parent_unk", w), den = paste0("n_local_unk", w)), D = D)
    }
    # 19: resource dependence (available case primary; complete case; log ratio)
    add("19", "resource dependence: rd_core and rd_core x score, available case", "H1",
        list(extra = list(RD = "rd_core", RDC = "rd_core * CD"), rhs = c("CD", "LE", "RD", "RDC")), terms = c("CD", "RD", "RDC"), D = D)
    add("19", "resource dependence: baseline on the available-case sample", "H1", list(filter = "!is.na(rd_core)"), D = D)
    add("19", "resource dependence: rd_core and rd_core x score, complete case", "H1",
        list(filter = "rd_all_coded == 1", extra = list(RD = "rd_core", RDC = "rd_core * CD"), rhs = c("CD", "LE", "RD", "RDC")), terms = c("CD", "RD", "RDC"), D = D)
    add("19", "resource dependence: baseline on the complete-case sample", "H1", list(filter = c("rd_all_coded == 1", "!is.na(rd_core)")), D = D)
    add("19", "resource dependence: rd_ratio and rd_ratio x score (alternative)", "H1",
        list(extra = list(RR = "rd_ratio", RRC = "rd_ratio * CD"), rhs = c("CD", "LE", "RR", "RRC")), terms = c("CD", "RR", "RRC"), D = D)
    add("19", "resource dependence: baseline on the rd_ratio sample", "H1", list(filter = "!is.na(rd_ratio)"), D = D)
    add("19", "resource dependence: host-country parent's rd_core and its interaction", "H3",
        list(filter = "!is.na(rd_core_hcp)", extra = list(RDH = "rd_core_hcp", RDHC = "rd_core_hcp * CD"), rhs = c("CDH", "LE", "RDH", "RDHC")), terms = c("CDH", "RDH", "RDHC"), D = D)
    add("19", "resource dependence: baseline on the host-country-parent rd sample", "H3", list(filter = "!is.na(rd_core_hcp)", rhs = c("CDH", "LE")), D = D)
    na_rows("6", "function ordering of kim2003global (convergent validity)", "H1, H3",
            "not run: the function ordering of kim2003global is not recorded in the repository and mapping it to Revelio's role_k10 functions would need an author judgment; [DATA: the ordering from the full text and a mapping decided by the PI]")
    saveRDS(rbindlist(ROB, fill = TRUE), rds("rob-static")); ROB <- list(); rm(D); gc(verbose = FALSE)
  }

  # ---------------------------------------------------------------- shock (H4a, H4b (i))
  if ("shock" %in% steps) {
    D <- derive(ctx$load(world, c("domb", "dom")))
    for (h in c("H4a", "H4bi")) {
      say("robustness shock %s", h)
      add("3", "clustered by dyad of all foreign parent countries (dyad_all)", h, list(vcov_main = list(dyad_all = ~dyad_all, ijv = ~ijv_id), boot_cluster = "dyad_all"), D = D)
      add("4", "5-hires cell rule", h, list(cell = "cell_hires5"), D = D)
      add("4", "3-employee cell rule", h, list(cell = "cell_emp3"), D = D)
      add("4", "10-employee cell rule", h, list(cell = "cell_emp10"), D = D)
      add("7", "imputed-score positions dropped", h, list(suffix = "_xi", cell = "xi"), D = D)
      add("7", "lookup-coded positions dropped", h, list(suffix = "_xl", cell = "xl"), D = D)
      add("9", "narrow REG list (16 codes, domain panel)", h, list(panel = "dom"), D = D)
      add("9", "continuous law_gov_importance (standardized) in place of REG (domain panel; forced deviation: no panel without a carve-out)", h,
          list(panel = "dom", regvar = "lgi_std"), D = D)
      add("11", "831 IJVs filed in a parent's Revelio family dropped", h, list(filter = "flag_jv_in_parent_family == 0"), D = D)
      add("12", "full period (formation year to 2025)", h, list(period = "full"), D = D)
      add("12", "share of unmapped prior employers as control", h, list(extra = list(UNM = "share_unmapped"), rhs = c("EPR", "EAR", "UNM")), D = D)
      add("13a", "all parents in Revelio", h, list(filter = "all_parents_in_revelio == 1"), D = D)
      add("13b", "strategic subset", h, list(filter = "strategic == 1"), D = D)
      add("13d", "listed IJVs dropped (Orbis listing status)", h, list(filter = "flag_listed == 0"), D = D)
      own_sample <- if (h == "H4a") OWNER_SAMPLE else paste(OWNER_SAMPLE, "& host_parent_guo %in% 1L")
      add("13d", "S13 exposure on the ultimate owner's country (Orbis-sourced IJVs)", h, list(treat = "exposed_guo", sample = own_sample), D = D)
      add("13e", "usability threshold 30 employees", h, list(filter = "usable_30 == 1"), D = D)
      add("14", "coverage ratio as control, 2015 on (absorbed by IJV x year effects: sample restriction only)", h,
          list(filter = c("year >= 2015", "!is.na(coverage_ratio)"), extra = list(COV = "coverage_ratio"), rhs = c("EPR", "EAR", "COV")), D = D)
      add("15a", "Ireland excluded (GB-IE IJVs dropped)", h, list(filter = "gb_ie == 0"), D = D)
      add("15d", "announcement onset: 2016-2025 as the post period", h, list(postvar = "post16", anticvar = NULL, rhs = "EPR"), D = D)
      add("15e", "placebo: onset 2013 on 2010-2015 data", h, list(filter = "year <= 2015", postvar = "post13", anticvar = NULL, rhs = "EPR"), D = D)
      add("15e", "placebo: third-country parent-parent pairs as exposed", h,
          list(treat = "s13_third_country", sample = paste("(s13_third_country == 1 | s13_control == 1) & parent_in_revelio == 1", if (h == "H4bi") "& host_parent == 1" else "")), D = D)
      add("15f", "IJVs formed before 2016 only", h, list(filter = "formed_pre2016 == 1"), D = D)
      add("17", "origin window 1 year", h, list(suffix = "_ow1"), D = D)
      add("17", "origin window 5 years", h, list(suffix = "_ow5"), D = D)
    }
    add("8", "shock x job_zone added", "H4a", list(extra = list(SHJZ = "TR * P * JZ"), rhs = c("EPR", "EAR", "SHJZ")), terms = c("EPR", "SHJZ"), D = D)
    add("10", "entrants counted as local or international by place of education", "H4a", list(y = "n_local_ent", den = "n_geo_ent"), D = D)
    add("15a", "GB-IE contrast: REG_B effect in GB-IE IJVs (one pair: IJV-clustered, descriptive)", "H4a",
        list(extra = list(EPRIE = "EPR * gb_ie", EPRNI = "EPR * (1 - gb_ie)"), rhs = c("EPRIE", "EPRNI", "EAR"), term = "EPRIE",
             vcov_main = list(ijv = ~ijv_id, dyad = ~dyad), boot = 0L), terms = c("EPRIE", "EPRNI"), D = D)
    add("15a", "REG_B effect by linked status: control-linked (Rule C) and other exposed IJVs", "H4a",
        list(extra = list(EPRCL = "EPR * control_linked", EPRNC = "EPR * (1 - control_linked)"), rhs = c("EPRCL", "EPRNC", "EAR"), term = "EPRCL", boot = 0L),
        terms = c("EPRCL", "EPRNC"), D = D)
    add("13c", "H4b (ii) with local parent-origin from the host-country parent's group only", "H4bii", list(y = "n_local_parent_hcp", boot = ctx$B_boot_rob), D = D)
    add("16", "history not observed (n_not_obs / n_hires) on exposed x post x REG_B (selection check)", "H4a", list(y = "n_not_obs", den = "n_hires"), D = D)
    # 9: secondary moderation form of H4 (continuous law_gov_importance x coord_dependence)
    mod_rhs <- c("EPR", "EPRC", "EAR", "EARC"); mod_ex <- list(EPRC = "EPR * CD", EARC = "EAR * CD")
    add("9", "secondary: moderation form, parent-origin share among local hires (host-parent IJVs)", "H4bii",
        list(panel = "dom", regvar = "lgi_std", fe = H4_FE, extra = mod_ex, rhs = mod_rhs, term = "EPRC", dir = 1, boot = ctx$B_boot_rob), terms = c("EPRC", "EPR"), D = D)
    add("9", "secondary: moderation form, local share (geographic axis, host-parent IJVs)", "H4bi",
        list(panel = "dom", regvar = "lgi_std", y = "n_local", extra = mod_ex, rhs = mod_rhs, term = "EPRC", boot = ctx$B_boot_rob), terms = c("EPRC", "EPR"), D = D)
    saveRDS(rbindlist(ROB, fill = TRUE), rds("rob-shock")); ROB <- list(); rm(D); gc(verbose = FALSE)
  }

  # ---------------------------------------------------------------- c1 (level panels) and H1 levels
  if ("c1" %in% steps) {
    D <- derive(ctx$load(world, c("lev", "levb", "sen")))
    lvl <- c(M = "middle_management", P = "professional", O = "operational")
    grad_ex <- c(setNames(sprintf("SH * (G == '%s')", lvl), paste0("SH", names(lvl))), setNames(sprintf("AN * (G == '%s')", lvl), paste0("AN", names(lvl))))
    for (h in c("C1a", "C1b")) {
      say("robustness %s", h)
      add("3", "clustered by dyad of all foreign parent countries (dyad_all)", h, list(vcov_main = list(dyad_all = ~dyad_all, ijv = ~ijv_id), boot_cluster = "dyad_all"), D = D)
      add("4", "5-hires cell rule", h, list(cell = "cell_hires5"), D = D)
      add("4", "3-employee cell rule", h, list(cell = "cell_emp3"), D = D)
      add("4", "10-employee cell rule", h, list(cell = "cell_emp10"), D = D)
      add("11", "831 IJVs filed in a parent's Revelio family dropped", h, list(filter = "flag_jv_in_parent_family == 0"), D = D)
      add("12", "full period (formation year to 2025)", h, list(period = "full"), D = D)
      add("12", "share of unmapped prior employers as control", h, list(extra = list(UNM = "share_unmapped"), rhs = c("SH", "AN", "UNM")), D = D)
      add("13a", "all parents in Revelio", h, list(filter = "all_parents_in_revelio == 1"), D = D)
      add("13b", "strategic subset", h, list(filter = "strategic == 1"), D = D)
      add("13d", "listed IJVs dropped (Orbis listing status)", h, list(filter = "flag_listed == 0"), D = D)
      add("13d", "S13 exposure on the ultimate owner's country (Orbis-sourced IJVs)", h, list(treat = "exposed_guo", sample = OWNER_SAMPLE), D = D)
      add("13e", "usability threshold 30 employees", h, list(filter = "usable_30 == 1"), D = D)
      add("14", "coverage ratio as control, 2015 on", h, list(filter = c("year >= 2015", "!is.na(coverage_ratio)"), extra = list(COV = "coverage_ratio"), rhs = c("SH", "AN", "COV")), D = D)
      add("15a", "Ireland excluded (GB-IE IJVs dropped)", h, list(filter = "gb_ie == 0"), D = D)
      add("15a", "GB-IE placebo: shock in GB-IE IJVs (one pair: IJV-clustered, descriptive)", h,
          list(extra = list(SHIE = "SH * gb_ie", SHNI = "SH * (1 - gb_ie)"), rhs = c("SHIE", "SHNI", "AN"), term = "SHIE", vcov_main = list(ijv = ~ijv_id, dyad = ~dyad), boot = 0L),
          terms = c("SHIE", "SHNI"), D = D)
      add("15b", "level gradient with IJV x year effects (difference from executive)", h,
          list(extra = as.list(grad_ex), rhs = names(grad_ex), fe = "ijv_id^G + G^year + ijv_id^year", term = "SHM", boot = 0L), terms = paste0("SH", names(lvl)), D = D)
      add("15b", "UK-hosted IJVs and their controls only", h, list(filter = "uk_host == 1"), D = D)
      add("15d", "announcement onset: 2016-2025 as the post period", h, list(postvar = "post16", anticvar = NULL, rhs = "SH"), D = D)
      add("15e", "placebo: onset 2013 on 2010-2015 data", h, list(filter = "year <= 2015", postvar = "post13", anticvar = NULL, rhs = "SH"), D = D)
      add("15e", "placebo: third-country parent-parent pairs as exposed", h, list(treat = "s13_third_country", sample = "(s13_third_country == 1 | s13_control == 1) & parent_in_revelio == 1"), D = D)
      add("15f", "IJVs formed before 2016 only", h, list(filter = "formed_pre2016 == 1"), D = D)
      if (h == "C1a") add("16", "history not observed (n_not_obs / n_hires) on the shock (selection check)", h, list(y = "n_not_obs", den = "n_hires"), D = D)
      add("18", "level mapping (b): executive 7, middle 5-6, professional 3-4, operational 1-2", h, list(panel = "levb"), D = D)
      add("18", "seven seniority codes as one linear term in the level gradient (IJV x year effects)", h,
          list(panel = "sen", extra = list(SHS = "SH * G", ANS = "AN * G"), rhs = c("SHS", "ANS"), term = "SHS", fe = "ijv_id^G + G^year + ijv_id^year", boot = 0L), D = D)
    }
    add("10", "entrants counted as local or international by place of education", "C1a", list(y = "n_local_ent", den = "n_geo_ent"), D = D)
    add("17", "origin window 1 year", "C1a", list(suffix = "_ow1"), D = D)
    add("17", "origin window 5 years", "C1a", list(suffix = "_ow5"), D = D)
    na_rows("17", "origin windows 1 and 5 years", "C1 (b)", "not built: n_intl_parent_home has no window variant in the panels")
    add("C1 check", "all international parent-origin hires in place of the home-country ones", "C1b", list(y = "n_intl_parent"), D = D)
    add("18", "level mapping (b)", "H1L", list(panel = "levb"), D = D)
    saveRDS(rbindlist(ROB, fill = TRUE), rds("rob-c1")); ROB <- list(); rm(D); gc(verbose = FALSE)
  }

  # ---------------------------------------------------------------- placebo: each non-REG domain in place of REG_B (15e)
  if ("placebo" %in% steps) {
    D <- ctx$load(world, "domb")
    pp <- prep(S$H4a, D); x <- pp$x[, .(ijv_id, G, year, Y, DEN, TR, P, A, REGV)]
    regdom <- unique(x[REGV == 1, G]); doms <- sort(unique(x$G))
    job <- list(x = x, fml = Y ~ EPR + EAR + offset(log(DEN)) | ijv_id^G + G^year + ijv_id^year)
    environment(job$fml) <- globalenv()
    one <- function(g) { x <- plc_job$x; r <- as.integer(x$G == g)
      data.table::set(x, j = "EPR", value = x$TR * x$P * r); data.table::set(x, j = "EAR", value = x$TR * x$A * r)
      m <- tryCatch(fixest::fepois(plc_job$fml, data = x, notes = FALSE, warn = FALSE), error = function(e) NULL)
      if (is.null(m) || !"EPR" %in% names(coef(m))) return(data.table::data.table(domain = g, estimate = NA_real_, events = NA_real_))
      data.table::data.table(domain = g, estimate = coef(m)[["EPR"]], events = sum(x$Y[x$EPR == 1])) }
    environment(one) <- globalenv()
    cl <- make_cl(ctx$workers); plc_job <- job
    parallel::clusterExport(cl, "plc_job", envir = environment())
    res <- rbindlist(parallel::parLapplyLB(cl, doms, one)); parallel::stopCluster(cl)
    res[, reg := domain %in% regdom]
    res[, rank_desc := frank(-estimate, na.last = "keep", ties.method = "min")]
    # domain labels are SOC minor-group codes (public); REG_B is the regulatory domain
    saveRDS(list(res = res, n = sum(!is.na(res$estimate)), reg_rank = res[reg == TRUE, rank_desc]), rds("rob-placebo"))
    rm(D); gc(verbose = FALSE)
  }

  # ---------------------------------------------------------------- pending samples (13b core, 13e threshold 10, 13d Capital IQ)
  # "pending" runs all three parts; "p13b", "p13e", "p13d" run one part each. Each part saves
  # <rds>/rob-pending-<item>.rds, so a part can be rerun alone. The robustness samples are
  # combined files (core_main plus the extra IJVs; their core_main rows equal the v2 main
  # build): panel-ijv-{domain,domain-b,level}-year-v2-<u10|core>.parquet with their own
  # panel-ijv-attributes-v2-<u10|core>.parquet. They are read directly, not appended.
  # "hold13e" (with p13e or pending) writes "not yet available" rows for 13e without reading
  # the u10 files (used while the u10 panels were being rebuilt on 2026-12-01).
  if (any(c("pending", "p13b", "p13e", "p13d") %in% steps)) {
    part <- function(x) "pending" %in% steps || x %in% steps
    find1 <- function(pat) { f <- list.files(paths$processed, pattern = pat, full.names = TRUE); if (length(f)) f[1] else NA_character_ }
    tests <- c("H1", "H2", "H3", "H4a", "H4bi", "C1a", "C1b")
    load_sample <- function(smp, fs, fa) {
      at <- as.data.table(arrow::read_parquet(fa, col_select = c("ijv_id", "s13_owner_link_dropped", "s13_frame_control", "eu_stake_band")))
      D <- list()
      for (k in names(fs)) {
        say("reading %s panel %s", smp, k)
        d <- read_panel_v2(k, file = fs[[k]])
        d[at, on = "ijv_id", `:=`(s13_owner_link_dropped = i.s13_owner_link_dropped, s13_frame_control = i.s13_frame_control, eu_stake_band = i.eu_stake_band)]
        if (k %in% c("dom", "domb")) d <- add_lgi_std(d)
        if (smp == "u10") d[is.na(usable_30), usable_30 := 0L]
        D[[k]] <- d
      }
      D
    }
    for (smp in c("core", "u10")) {
      item <- if (smp == "core") "13b" else "13e"
      if (!part(paste0("p", item))) next
      lab <- if (smp == "core") "core (core_main plus the core IJVs outside it)" else "usability threshold 10 employees"
      fs <- c(dom = find1(sprintf("^panel-ijv-domain-year-v2-%s\\.parquet$", smp)), domb = find1(sprintf("^panel-ijv-domain-b-year-v2-%s\\.parquet$", smp)),
              lev = find1(sprintf("^panel-ijv-level-year-v2-%s\\.parquet$", smp)))
      fa <- find1(sprintf("^panel-ijv-attributes-v2-%s\\.parquet$", smp))
      hold <- smp == "u10" && "hold13e" %in% ctx$steps
      if (ctx$syn || anyNA(fs) || is.na(fa) || hold) {
        na_rows(item, lab, sapply(S[tests], `[[`, "id"),
                if (hold) "not yet available: the u10 panels are being rebuilt with S13 exposure for the extra IJVs (data/processed/panel-ijv-*-year-v2-u10.parquet)"
                else sprintf("not yet available: the %s sample is being pulled or built (expected data/processed/panel-ijv-{domain,domain-b,level}-year-v2-%s.parquet and panel-ijv-attributes-v2-%s.parquet)", smp, smp, smp))
      } else {
        D <- load_sample(smp, fs, fa)
        for (h in tests) add(item, lab, h, list(), D = D)
        rm(D); gc(verbose = FALSE)
      }
      saveRDS(rbindlist(ROB, fill = TRUE), rds(paste0("rob-pending-", item))); ROB <- list()
    }
    if (part("p13d")) {
      fc <- find1("^ijv-listing-ciq-v[0-9]+\\.parquet$")
      lab13d <- "listed IJVs dropped, Orbis and Capital IQ listing status (flag_listed_any; Capital IQ listing rule proposed, not yet accepted by the PI)"
      if (ctx$syn || is.na(fc)) {
        na_rows("13d", lab13d, sapply(S[tests], `[[`, "id"),
                "not yet available: the Capital IQ listing status is being pulled (expected data/processed/ijv-listing-ciq-v1.parquet from code/R/03b_listing_ciq.R, column flag_listed_any)")
      } else {
        lc <- as.data.table(arrow::read_parquet(fc, col_select = c("ijv_id", "flag_listed_any")))
        listed_ids <- lc[flag_listed_any %in% 1L, ijv_id]
        D <- ctx$load(world, c("dom", "domb", "lev"))
        for (k in names(D)) D[[k]] <- D[[k]][, listed_ciq := as.integer(ijv_id %in% listed_ids)]
        for (h in tests) add("13d", lab13d, h, list(filter = "listed_ciq == 0"), D = D)
        for (i in seq_along(ROB)) ROB[[i]][, note := "Capital IQ listing rule proposed, not yet accepted by the PI"]
        rm(D)
      }
      saveRDS(rbindlist(ROB, fill = TRUE), rds("rob-pending-13d")); ROB <- list()
    }
  }

  # ---------------------------------------------------------------- bands: stake bands of part C, section 2 (C1)
  if ("bands" %in% steps) {
    D <- ctx$load(world, "lev")
    if (!"eu_stake_band" %in% names(D$lev)) D$lev[, eu_stake_band := fifelse(control_linked == 1L, "above_50", fifelse(uk_host == 1L & exposed == 1L, "below_50", NA_character_))]
    bx <- list(SHB1 = "SH * uk_host * (eu_stake_band %in% 'below_50')", SHB2 = "SH * uk_host * (eu_stake_band %in% 'exactly_50')",
               SHB3 = "SH * uk_host * (eu_stake_band %in% 'above_50')", SHEU = "SH * (1 - uk_host)",
               ANB1 = "AN * uk_host * (eu_stake_band %in% 'below_50')", ANB2 = "AN * uk_host * (eu_stake_band %in% 'exactly_50')",
               ANB3 = "AN * uk_host * (eu_stake_band %in% 'above_50')", ANEU = "AN * (1 - uk_host)")
    bands_n <- D$lev[main_period == 1 & cell_emp5 == 1 & s13_sample == 1 & parent_in_revelio == 1 & exposed == 1,
                     .(ijvs = uniqueN(ijv_id)), by = .(band = fifelse(uk_host == 1L, fifelse(is.na(eu_stake_band), "UK-hosted, band missing", eu_stake_band), "EU, EEA or CH-hosted"))]
    for (h in c("C1a", "C1b"))
      add("Part C", "stake bands of the EU, EEA or Swiss parent (UK-hosted exposed IJVs) and EU-hosted exposed IJVs", h,
          list(extra = bx, rhs = names(bx), term = "SHB1", boot = 0L), terms = c("SHB1", "SHB2", "SHB3", "SHEU"), D = D)
    rows <- rbindlist(ROB, fill = TRUE); ROB <- list()
    lab <- c(SHB1 = "UK-hosted, EU stake below 50", SHB2 = "UK-hosted, EU stake exactly 50", SHB3 = "UK-hosted, EU stake above 50 (Rule C control-linked)", SHEU = "EU, EEA or CH-hosted with a UK parent")
    saveRDS(list(rows = rows, n = bands_n), rds("rob-bands"))
    tb <- rows[, .(Test = id, Group = lab[term], `Estimate [95% CI, dyad]` = fmt_ci(estimate, ci_low_dyad, ci_high_dyad), `Percent change` = fmt(pct, 1),
                   `Events in treated cells` = fmt_n(events_term1), `Cells used` = fmt_n(cells_used),
                   Note = fifelse(separated %in% TRUE, "separation: estimate not finite", ""))]
    write_tab(tb, "tab-s7-stake-bands", title = "C1 by stake band (part C, section 2, reporting rule)", dir = dirs$tables,
              notes = sprintf("Poisson with offset log(n_geo); IJV x level and level x year fixed effects; level panel, S13 sample with a parent in Revelio, 2010-2025, at least 5 employees; shock and anticipation terms split by group; 95 percent intervals clustered by dyad (no bootstrap: reporting rule, not a test). Exposed IJVs by group: %s.",
                              paste(sprintf("%s %s", bands_n$band, fmt_n(bands_n$ijvs)), collapse = "; ")))
    rm(D)
  }

  # ---------------------------------------------------------------- tables and figures
  if ("tables" %in% steps) {
    fin <- readRDS(rds("final")); st <- readRDS(rds("static")); sh <- readRDS(rds("shock")); c1 <- readRDS(rds("c1"))
    parts <- intersect(c("rob-static", "rob-shock", "rob-c1", "rob-pending-13b", "rob-pending-13e", "rob-pending-13d"), sub("\\.rds$", "", list.files(dirs$rds)))
    R <- rbindlist(lapply(parts, function(p) readRDS(rds(p))), fill = TRUE)
    # items 1 to 3 from the baseline run (04_estimate.R)
    base_items <- rbindlist(list(
      rbindlist(st$core, fill = TRUE)[variant %in% c("fractional logit", "linear, weighted", "linear, unweighted")][, item := "1"],
      rbindlist(sh$core, fill = TRUE)[variant %in% c("fractional logit", "linear, weighted", "linear, unweighted")][, item := "1"],
      rbindlist(c1$core[c("C1a", "C1b")], fill = TRUE)[variant %in% c("fractional logit", "linear, weighted", "linear, unweighted")][, item := "1"]), fill = TRUE)
    R <- rbind(base_items, R, fill = TRUE)
    ref <- c(H1 = fin$b$H1$estimate, H2 = fin$b$H2$estimate, H3 = fin$b$H3$estimate, H4a = fin$b$H4a$estimate, `H4b (i)` = fin$b$H4bi$estimate,
             `H4b (ii)` = fin$b$H4bii$estimate, `C1 (a)` = fin$b$C1a$estimate, `C1 (b)` = fin$b$C1b$estimate)
    pick <- function(r, stem) { v <- r$vcov_main; if (is.na(v)) return(NA_real_); r[[paste0(stem, "_", v)]] }
    R[, `:=`(ci_low = NA_real_, ci_high = NA_real_, p_main = NA_real_)]
    for (i in seq_len(nrow(R))) if (!is.na(R$vcov_main[i])) {
      set(R, i, "ci_low", R[[paste0("ci_low_", R$vcov_main[i])]][i]); set(R, i, "ci_high", R[[paste0("ci_high_", R$vcov_main[i])]][i])
      set(R, i, "p_main", R[[paste0("p1_", R$vcov_main[i])]][i])
    }
    R[, decisive_term := term %in% c("CD", "LE", "CDH", "EPR", "SH")]
    R[, same_sign := fifelse(decisive_term & id %in% names(ref) & !is.na(estimate), sign(estimate) == sign(ref[id]), NA)]
    R[grepl("placebo|history not observed|secondary|GB-IE contrast|linked status", variant), same_sign := NA]
    R[, item_num := as.numeric(sub("[a-z]$", "", sub("C1 check", "15.5", item)))]
    setorder(R, item_num, item, id)
    saveRDS(R, rds("rob-all"))
    out_tab <- function(ids, name, title, notes) {
      x <- R[id %in% ids]
      if (!nrow(x)) return(invisible())
      tab <- x[, .(Item = item, Test = id, Variant = variant, Term = term, Estimator = estimator,
                   `Estimate [95% CI]` = fmt_ci(estimate, ci_low, ci_high), `CI basis` = fifelse(is.na(vcov_main), "", vcov_main),
                   `p (one-sided, predicted direction)` = fmt_p(p_main), `Bootstrap p (one-sided)` = fmt_p(fifelse(id %in% c("C1 (b)"), p_boot_neg, p_boot_pos)),
                   `Percent change` = fmt(pct, 1), `pp` = fmt(fifelse(estimator == "frac", ame_pp, pp), 2), `Cells used` = fmt_n(cells_used), IJVs = fmt_n(ijvs),
                   `Exposed IJVs (dyads)` = fifelse(is.na(exposed_ijvs), "", sprintf("%s (%s)", fmt_n(exposed_ijvs), fmt_n(exposed_clusters))),
                   `Same sign as baseline` = fifelse(is.na(same_sign), "", as.character(same_sign)), Note = fifelse(is.na(note), fifelse(separated %in% TRUE, "separated: no outcome event in treated cells", ""), note))]
      write_tab(tab, name, title = title, notes = notes, dir = dirs$tables)
    }
    out_tab(c("H1", "H2", "H3", "H1 levels (exploratory)"), "tab-s7-robustness-static", "Robustness set, H1 to H3 (part B, section 5)",
      paste("Poisson with offset as in the baseline unless the row says otherwise (fractional logit: AME in pp; linear: 100 x coefficient); IJV x year fixed effects; 95 percent intervals two-way clustered by IJV and the grain's groups (t, G-1 df); p from the same clustered errors (the permutation p decides only in the baseline).",
            "Items follow the plan's numbering; items 1 to 3 come from 04_estimate.R. CD = coord_dependence, LE = local_embeddedness, CDH = cd_host; RD, RDC, RR, RRC, RDH, RDHC: resource-dependence terms and their interactions with the score; JZ = job_zone; UNM = share_unmapped; COV = coverage ratio (absorbed).",
            "Bounds: unknown histories added to the denominator (and to the numerator for the upper bound). Robustness results cannot raise a classification."))
    out_tab(c("H4a", "H4b (i)", "H4b (ii)"), "tab-s7-robustness-shock", "Robustness set, H4a and H4b (part B, section 5)",
      paste("Poisson with offset; IJV x domain, domain x year and IJV x year fixed effects (H4b (ii): domain x year and IJV x year with exposed x REG as regressor); domain-b panel (REG_B) unless the row says otherwise; 95 percent intervals clustered by dyad unless stated; bootstrap p from the cluster score bootstrap by dyad with the null imposed (999 draws).",
            "EPR = exposed x post x REG_B; EAR = anticipation term; EPRC = EPR x coord_dependence (moderation form, secondary); SHJZ = exposed x post x job_zone; EPRIE/EPRNI = EPR in GB-IE and other IJVs; EPRCL/EPRNC = EPR in control-linked and other exposed IJVs."))
    out_tab(c("C1 (a)", "C1 (b)", "C1 (c)"), "tab-s7-robustness-c1", "Robustness set, C1 (part B, section 5 and the C1 block checks)",
      paste("Poisson with offset; IJV x level and level x year fixed effects (level gradient rows add IJV x year); level panel mapping (a) unless the row says otherwise; 95 percent intervals clustered by dyad unless stated; bootstrap p from the cluster score bootstrap by dyad (999 draws).",
            "SH = exposed x post; SHM/SHP/SHO = shock at middle management, professional, operational minus executive; SHS = shock x seniority code; SHIE/SHNI = shock in GB-IE and other exposed IJVs."))
    pl <- readRDS(rds("rob-placebo"))
    write_tab(pl$res[order(rank_desc)][, .(Domain = domain, `REG_B` = reg, Estimate = fmt(estimate), `Events in treated cells` = fmt_n(events), Rank = rank_desc)],
              "tab-s7-placebo-domains", title = "Placebo 15e: each domain in place of REG_B in the H4a model", dir = dirs$tables,
              notes = sprintf("H4a model (Poisson, n_local / n_geo, IJV x domain, domain x year and IJV x year fixed effects, S13 sample, 2010-2025, at least 5 employees) with exposed x post x 1[domain = d] for each domain d; domains are SOC minor groups (public codes) and REG_B. Rank 1 = largest estimate; REG_B rank %s of %d estimated domains.",
                              paste(pl$reg_rank, collapse = ","), pl$n))
    library(ggplot2)
    g <- ggplot(pl$res[!is.na(estimate)], aes(estimate)) + geom_histogram(bins = 30, fill = "grey70") +
      geom_vline(data = pl$res[reg == TRUE], aes(xintercept = estimate), colour = "black", linewidth = 0.8) +
      labs(x = "Exposed x post x domain coefficient (log local share)", y = "Domains", title = sprintf("Placebo domains for H4a: REG_B (line) ranks %s of %d", paste(pl$reg_rank, collapse = ","), pl$n)) +
      theme_minimal(base_size = 10)
    save_fig(g, "fig-s7-placebo-domains", dirs$figures, h = 3.5)
    fz <- R[decisive_term == TRUE & estimator == "pois" & id %in% names(ref) & !is.na(estimate) & !id %in% c("H4b (ii)")]
    fz <- fz[!grepl("^bound|history not observed|^resource dependence: baseline|placebo|secondary|GB-IE contrast|linked status", variant)]
    fz[, lab := sprintf("%s %s", item, substr(variant, 1, 55))]
    g <- ggplot(fz, aes(x = estimate, y = reorder(lab, -item_num))) + geom_vline(data = data.table(id = names(ref), r = ref)[id %in% fz$id], aes(xintercept = r), colour = "grey40") +
      geom_vline(xintercept = 0, linetype = 2) + geom_errorbar(aes(xmin = ci_low, xmax = ci_high), width = 0, orientation = "y", colour = "grey50") + geom_point(size = 0.9) +
      facet_wrap(~id, scales = "free_x", ncol = 4) + labs(x = "Coefficient (grey line: baseline)", y = NULL, title = "Robustness set: decisive term under each variant") +
      theme_minimal(base_size = 7)
    save_fig(g, "fig-s7-robustness-forest", dirs$figures, w = 11, h = 9)
    say("robustness tables written: %d rows", nrow(R))
  }
}
