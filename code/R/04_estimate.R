# 04_estimate.R
# Stage 7, baseline models of the pre-analysis plan pap-v1.0 / pap-v1.1
# (reviews/gate-5-pre-analysis-plan.md, part B, sections 0 to 4, with the
# 2026-12-01 rows of docs/decisions.md): H1, H2, H3 (static, permutation test
# over domains decisive), H4a and H4b (S13 triple difference, cluster score
# bootstrap by dyad decisive), C1 (S13 mobility channel on the level panel), the
# H4a event study with the pooled-lead pre-trend rule, HonestDiD, the core checks
# of section 3, Holm's adjustment over the six family members and the
# classification of each hypothesis. The levels part of H1 is exploratory and is
# reported apart. Model library: code/R/functions/estimation.R (built on the stage
# 5 helpers in code/R/functions/simulate_domain_panel.R).
#
# Superseded content: the earlier version of this file modeled the draft
# hypotheses of 2026-11-23 at the function grain; it was replaced on 2026-12-01.
# Its helpers live on, labeled legacy, in code/R/functions/estimation_legacy.R.
#
# Run from the repository root (Rscript: "C:/Program Files/R/R-4.6.1/bin/Rscript.exe"):
#   Rscript code/R/04_estimate.R synthetic [effect|null] [steps]   simulated twins with planted effects
#   Rscript code/R/04_estimate.R real [steps]                      the v2 panels (gate 6 approved)
# Steps, in order: static perm shock c1 levels final (default: all). Each step saves
# its results to <rds>/<step>.rds, so a step can be rerun alone; "final" reads them all.
#   real:      rds in data/interim/stage7/ (gitignored); tables in manuscript/tables/
#              (tab-s7-*.md and .tex), figures in manuscript/figures/ (fig-s7-*.png, .pdf)
#   synthetic: rds in data/interim/stage7-synthetic-<world>/; tables, figures and the
#              recovery report in data/synthetic/stage7-synthetic-2026-12-01/<world>/
# Run times on the PI's computer (real): static about 3 min, perm about 10 min
# (12 workers), shock about 6 min, c1 about 3 min, levels and final under 1 min.
# Seeds: set.seed(20261125) before every permutation and bootstrap (plan B0.5).

source("code/R/00_setup.R")
source("code/R/functions/estimation.R")
require_pkgs(c("arrow", "fixest", "modelsummary", "HonestDiD", "ggplot2", "parallel"))
ctx <- stage7_setup(commandArgs(trailingOnly = TRUE))
if (!ctx$syn) {
  st <- grep("^Status:", readLines("reviews/gate-6-panel.md"), value = TRUE)[1]
  if (!grepl("^Status:\\s*APPROVED", st)) stop("real_data_lock: gate 6 is not approved (", st, ")", call. = FALSE)
}
STEPS <- c("static", "perm", "shock", "c1", "levels", "final")
steps <- if (length(ctx$steps)) intersect(STEPS, ctx$steps) else STEPS
S <- base_specs()
sgn <- function(x) ifelse(is.na(x), NA, sign(x))

for (world in ctx$worlds) {
  dirs <- ctx$dirs(world); invisible(lapply(dirs, dir.create, recursive = TRUE, showWarnings = FALSE))
  rds <- function(n) file.path(dirs$rds, paste0(n, ".rds"))
  say("=== world: %s; steps: %s", world, paste(steps, collapse = " "))

  # ---- static: H1, H2, H3 with core checks; H3 boundary ----------------------------------
  if ("static" %in% steps) {
    D <- ctx$load(world, "dom"); set.seed(ctx$seed)
    base <- list(); core <- list()
    for (h in c("H1", "H2", "H3")) {
      say("static %s", h)
      base[[h]] <- run_spec(S[[h]], D, terms = S[[h]]$rhs)
      core[[h]] <- rbindlist(list(
        run_spec(S[[h]], D, mods = list(variant = "fractional logit"), est = "frac"),
        run_spec(S[[h]], D, mods = list(variant = "linear, weighted"), est = "lin"),
        run_spec(S[[h]], D, mods = list(variant = "linear, unweighted"), est = "linu"),
        run_spec(S[[h]], D, mods = list(variant = "without imputed-score positions", suffix = "_xi", cell = "xi", filter = "score_imputed_domain == 0")),
        run_spec(S[[h]], D, mods = list(variant = "5-hires cell rule", cell = "cell_hires5"))), fill = TRUE)
    }
    say("H3 boundary")
    f3b <- run_spec(S$H3B, D, keep_model = TRUE)
    x3 <- f3b$pp$x[obs(f3b$model)]
    nohost_pos <- x3[HP == 0 & Y > 0, uniqueN(ijv_id)]
    set.seed(ctx$seed)
    sb3 <- score_boot2(f3b$pp$x, "CDN", c("CD", "LE"), ST_FE, "ijv_id", B = ctx$B_boot)
    h3_eff <- x3[, .(any_pos = any(Y > 0)), by = .(ijv_id, year)][, .(ijv_years_with_local_parent_hire = sum(any_pos), ijv_years = .N)]
    saveRDS(list(base = base, core = core, h3b = f3b$row, h3b_boot = sb3, h3b_nohost_ijvs_pos = nohost_pos,
                 h3b_boot_decisive = nohost_pos < 50, h3_effective = h3_eff,
                 iqr = c(cd = group_iqr(D, "dom", "coord_dependence"), le = group_iqr(D, "dom", "local_embeddedness")),
                 n_domains = uniqueN(D$dom$domain)), rds("static"))
    rm(D); gc(verbose = FALSE)
  }

  # ---- perm: permutation test over domains (decisive for H1 to H3) -----------------------
  if ("perm" %in% steps) {
    D <- ctx$load(world, "dom")
    cl <- make_cl(ctx$workers); on.exit(try(parallel::stopCluster(cl), silent = TRUE), add = TRUE)
    out <- list()
    for (h in c("H1", "H2", "H3")) {
      pp <- prep(S[[h]], D); m <- fit_prep(pp)
      G <- uniqueN(pp$x[obs(m)]$G)
      set.seed(ctx$seed); perms <- replicate(ctx$B_perm, sample.int(G))
      say("permutation %s: %d groups, B = %d", h, G, ctx$B_perm)
      out[[h]] <- perm_static(pp, m, perms, cl)
    }
    parallel::stopCluster(cl)
    saveRDS(out, rds("perm")); rm(D); gc(verbose = FALSE)
  }

  # ---- shock: H4a, H4b, event study, pre-trend rule, HonestDiD ---------------------------
  if ("shock" %in% steps) {
    D <- ctx$load(world, c("domb", "dom"))
    base <- list(); core <- list(); es <- list()
    for (h in c("H4a", "H4bi", "H4bii")) {
      say("shock %s", h); set.seed(ctx$seed)
      base[[h]] <- run_spec(S[[h]], D, mods = list(boot = ctx$B_boot), terms = S[[h]]$rhs)
    }
    for (h in c("H4a", "H4bi")) {
      set.seed(ctx$seed)
      core[[h]] <- rbindlist(list(
        run_spec(S[[h]], D, mods = list(variant = "fractional logit"), est = "frac"),
        run_spec(S[[h]], D, mods = list(variant = "linear, weighted"), est = "lin"),
        run_spec(S[[h]], D, mods = list(variant = "linear, unweighted"), est = "linu"),
        run_spec(S[[h]], D, mods = list(variant = "narrow REG list", panel = "dom", boot = ctx$B_boot_rob)),
        run_spec(S[[h]], D, mods = list(variant = "5-hires cell rule", cell = "cell_hires5", boot = ctx$B_boot_rob))), fill = TRUE)
      say("event study %s", h); set.seed(ctx$seed)
      es[[h]] <- event_study(prep(S[[h]], D), "TRR", B = ctx$B_boot, B_cov = ctx$B_boot)
    }
    say("HonestDiD"); hd <- tryCatch(honest(es$H4a), error = function(e) { say("HonestDiD failed: %s", conditionMessage(e)); NULL })
    # anticipation window (section 2, rule 3): the pooled 2016-2020 term of the H4a model
    pp4 <- prep(S$H4a, D); set.seed(ctx$seed)
    sb_ant <- score_boot2(pp4$x, "EAR", "EPR", S$H4a$fe, "dyad", B = ctx$B_boot)
    set.seed(ctx$seed)
    post16 <- run_spec(S$H4a, D, mods = list(variant = "post period 2016-2025", postvar = "post16", anticvar = NULL, rhs = "EPR", boot = ctx$B_boot))
    lead_cells <- es$H4a$treated_cells_by_year[year %in% 2010:2012]
    for (h in names(es)) { es[[h]]$m_pool <- NULL; es[[h]]$m_sep <- NULL }
    saveRDS(list(base = base, core = core, es = es, honest = hd, antic = sb_ant, post16 = post16,
                 lead_cells = lead_cells, pool_leads_display = any(lead_cells$N < 25) || nrow(lead_cells) < 3), rds("shock"))
    rm(D); gc(verbose = FALSE)
  }

  # ---- c1: mobility channel on the level panel --------------------------------------------
  if ("c1" %in% steps) {
    D <- ctx$load(world, "lev")
    base <- list(); core <- list(); es <- list()
    for (h in c("C1a", "C1b")) {
      say("C1 %s", h); set.seed(ctx$seed)
      base[[h]] <- run_spec(S[[h]], D, mods = list(boot = ctx$B_boot), terms = S[[h]]$rhs)
      core[[h]] <- rbindlist(list(
        run_spec(S[[h]], D, mods = list(variant = "fractional logit"), est = "frac"),
        run_spec(S[[h]], D, mods = list(variant = "linear, weighted"), est = "lin"),
        run_spec(S[[h]], D, mods = list(variant = "linear, unweighted"), est = "linu")), fill = TRUE)
      set.seed(ctx$seed)
      es[[h]] <- event_study(prep(S[[h]], D), "TR", B = ctx$B_boot, B_cov = 199L)
      es[[h]]$m_pool <- NULL; es[[h]]$m_sep <- NULL; es[[h]]$V_boot <- NULL
    }
    set.seed(ctx$seed)
    base$C1c <- run_spec(S$C1c, D, mods = list(boot = ctx$B_boot), terms = S$C1c$rhs)
    base$C1c_ruleL <- run_spec(S$C1c, D, mods = list(variant = "Rule L (no control_linked term)", rhs = c("SH", "SHUK", "AN", "ANUK"), term = "SH"), terms = c("SH", "SHUK"))
    lvl <- c(E = "executive", M = "middle_management", P = "professional", O = "operational")
    ex <- c(setNames(sprintf("SH * (G == '%s')", lvl), paste0("SH", names(lvl))), setNames(sprintf("AN * (G == '%s')", lvl), paste0("AN", names(lvl))))
    core$levels <- run_spec(S$C1a, D, mods = list(variant = "level-specific shock terms", extra = as.list(ex), rhs = names(ex), term = "SHE"),
                            terms = paste0("SH", names(lvl)))
    core$levels[, level := lvl[sub("^SH", "", term)]]
    n_cl <- D$lev[main_period == 1 & cell_emp5 == 1 & s13_sample == 1 & parent_in_revelio == 1 & control_linked == 1, .(ijvs = uniqueN(ijv_id), pairs = uniqueN(dyad))]
    saveRDS(list(base = base, core = core, es = es, control_linked = n_cl), rds("c1"))
    rm(D); gc(verbose = FALSE)
  }

  # ---- levels: H1 levels part (exploratory) ------------------------------------------------
  if ("levels" %in% steps) {
    D <- ctx$load(world, "lev")
    saveRDS(list(base = run_spec(S$H1L, D)), rds("levels")); rm(D)
  }

  # ---- final: Holm, core checks, classification, tables, figures ------------------------
  if ("final" %in% steps) {
    st <- readRDS(rds("static")); pm <- readRDS(rds("perm")); sh <- readRDS(rds("shock")); c1 <- readRDS(rds("c1")); lv <- readRDS(rds("levels"))
    trow <- function(r, t) r[term == t][1]
    b <- list(H1 = trow(st$base$H1, "CD"), H2 = trow(st$base$H2, "LE"), H3 = trow(st$base$H3, "CDH"),
              H4a = trow(sh$base$H4a, "EPR"), H4bi = trow(sh$base$H4bi, "EPR"), H4bii = trow(sh$base$H4bii, "EPR"),
              C1a = trow(c1$base$C1a, "SH"), C1b = trow(c1$base$C1b, "SH"))
    p1 <- c(H1 = pm$H1$p1_perm, H2 = pm$H2$p1_perm, H3 = pm$H3$p1_perm, H4a = b$H4a$p_boot_pos, H4bi = b$H4bi$p_boot_pos,
            C1 = max(b$C1a$p_boot_pos, b$C1b$p_boot_neg))
    holm <- p.adjust(p1, "holm")
    same <- function(ref, r, t) { x <- r[term == t]; setNames(sgn(x$estimate) == sgn(ref), x$variant) }
    core_static <- lapply(c(H1 = "CD", H2 = "LE", H3 = "CDH"), function(t) NULL)
    for (h in c("H1", "H2", "H3")) {
      cr <- st$core[[h]]; t <- S[[h]]$term
      core_static[[h]] <- c("(b) fractional logit and linear same sign" = all(same(b[[h]]$estimate, cr[variant %in% c("fractional logit", "linear, weighted")], t)),
                            "(c) without imputed-score positions same sign" = unname(same(b[[h]]$estimate, cr[variant == "without imputed-score positions"], t)),
                            "(d) 5-hires cell rule same sign" = unname(same(b[[h]]$estimate, cr[variant == "5-hires cell rule"], t)))
    }
    core_h4 <- list()
    for (h in c("H4a", "H4bi")) {
      cr <- sh$core[[h]]
      core_h4[[h]] <- c("(a) pre-trend rule passes" = isTRUE(sh$es[[h]]$pretrend_pass),
                        "(b) fractional logit and linear same sign" = all(same(b[[h]]$estimate, cr[variant %in% c("fractional logit", "linear, weighted")], "EPR")),
                        "(c) alternative REG list (narrow) same sign" = unname(same(b[[h]]$estimate, cr[variant == "narrow REG list"], "EPR")),
                        "(d) 5-hires cell rule same sign" = unname(same(b[[h]]$estimate, cr[variant == "5-hires cell rule"], "EPR")))
    }
    core_c1 <- c("pre-trend rule passes, (a)" = isTRUE(c1$es$C1a$pretrend_pass), "pre-trend rule passes, (b)" = isTRUE(c1$es$C1b$pretrend_pass),
                 "(a) fractional logit and linear same sign" = all(same(b$C1a$estimate, c1$core$C1a[variant %in% c("fractional logit", "linear, weighted")], "SH")),
                 "(b) fractional logit and linear same sign" = all(same(b$C1b$estimate, c1$core$C1b[variant %in% c("fractional logit", "linear, weighted")], "SH")),
                 "(a) positive at all four levels" = all(c1$core$levels$estimate > 0))
    p2 <- c(H1 = pm$H1$p2_perm, H2 = pm$H2$p2_perm, H3 = pm$H3$p2_perm, H4a = b$H4a$p_boot2, H4bi = b$H4bi$p_boot2)
    est <- c(H1 = b$H1$estimate, H2 = b$H2$estimate, H3 = b$H3$estimate, H4a = b$H4a$estimate, H4bi = b$H4bi$estimate)
    verdict <- c()
    for (h in c("H1", "H2", "H3")) verdict[h] <- classify(est[[h]], 1, p1[[h]], holm[[h]], p2[[h]], core_static[[h]])
    ta <- sh$es$H4a$trend_adj
    trend_ok_4a <- !isTRUE(sh$es$H4a$pretrend_pass) && ta$estimate > 0 && ta$p_boot_pos < 0.05
    verdict["H4a"] <- classify(est[["H4a"]], 1, p1[["H4a"]], holm[["H4a"]], p2[["H4a"]], core_h4$H4a, trend_ok_4a)
    # H4b: decision rule of its block
    comp_against <- b$H4bii$estimate > 0 && b$H4bii$p_boot2 < 0.05
    h4a_ok <- verdict[["H4a"]] %in% c("support", "partial support")
    pass_i_holm <- est[["H4bi"]] > 0 && holm[["H4bi"]] < 0.05; pass_i <- est[["H4bi"]] > 0 && p1[["H4bi"]] < 0.05
    i_against <- est[["H4bi"]] < 0 && b$H4bi$p_boot2 < 0.05   # common rule of section 3 applied to test (i)
    verdict["H4b"] <- if (comp_against || i_against) "evidence against" else if (pass_i_holm && all(core_h4$H4bi) && h4a_ok) "support" else
      if (pass_i_holm || pass_i) "partial support" else "no support"
    # C1: decision rule of its block
    a_ok <- b$C1a$estimate > 0 && b$C1a$p_boot_pos < 0.05; b_ok <- b$C1b$estimate < 0 && b$C1b$p_boot_neg < 0.05
    c1_against <- (b$C1a$estimate < 0 && b$C1a$p_boot2 < 0.05) || (b$C1b$estimate > 0 && b$C1b$p_boot2 < 0.05)
    verdict["C1"] <- if (c1_against) "evidence against" else if (holm[["C1"]] < 0.05 && all(core_c1)) "support" else
      if (a_ok && b_ok) "partial support" else "no support"
    causal_h4a <- isTRUE(sh$es$H4a$pretrend_pass) && isTRUE(sh$honest$rm1_excludes_zero)
    fam <- data.table(member = names(p1), p_one_sided = p1, p_holm = holm)
    saveRDS(list(b = b, p1 = p1, p2 = p2, holm = holm, verdict = verdict, core_static = core_static, core_h4 = core_h4, core_c1 = core_c1,
                 causal_h4a = causal_h4a, trend_ok_4a = trend_ok_4a, family = fam), rds("final"))

    # ---------------- tables ----------------
    sid <- c(H1 = "H1", H2 = "H2", H3 = "H3", H4a = "H4a", H4bi = "H4b (i)", C1 = "C1")
    ptype <- c(H1 = "permutation over domains", H2 = "permutation over domains", H3 = "permutation over domains",
               H4a = "cluster score bootstrap by dyad", H4bi = "cluster score bootstrap by dyad", C1 = "max of (a), (b) score bootstrap p")
    row_of <- list(H1 = b$H1, H2 = b$H2, H3 = b$H3, H4a = b$H4a, H4bi = b$H4bi, C1 = b$C1a)
    conf <- rbindlist(lapply(names(sid), function(h) {
      r <- row_of[[h]]; v <- r$vcov_main
      data.table(Test = sid[[h]], Term = c(H1 = "coord_dependence", H2 = "local_embeddedness", H3 = "cd_host", H4a = "exposed x post x REG_B",
                                           H4bi = "exposed x post x REG_B", C1 = "exposed x post: (a) local; (b) intl parent-origin home")[[h]],
                 Estimate = if (h == "C1") sprintf("(a) %s; (b) %s", fmt_ci(b$C1a$estimate, b$C1a$ci_low_dyad, b$C1a$ci_high_dyad), fmt_ci(b$C1b$estimate, b$C1b$ci_low_dyad, b$C1b$ci_high_dyad))
                            else fmt_ci(r$estimate, r[[paste0("ci_low_", v)]], r[[paste0("ci_high_", v)]]),
                 `CI basis` = c(H1 = "two-way (IJV, domain)", H2 = "two-way (IJV, domain)", H3 = "two-way (IJV, domain)", H4a = "dyad", H4bi = "dyad", C1 = "dyad")[[h]],
                 `IJV-clustered CI` = if (h == "C1") sprintf("(a) [%s, %s]; (b) [%s, %s]", fmt(b$C1a$ci_low_ijv), fmt(b$C1a$ci_high_ijv), fmt(b$C1b$ci_low_ijv), fmt(b$C1b$ci_high_ijv))
                                      else sprintf("[%s, %s]", fmt(r$ci_low_ijv), fmt(r$ci_high_ijv)),
                 `Percent change [95% CI]` = if (h == "C1") sprintf("(a) %s; (b) %s", fmt_ci(b$C1a$pct, b$C1a$pct_low, b$C1a$pct_high, 1), fmt_ci(b$C1b$pct, b$C1b$pct_low, b$C1b$pct_high, 1))
                                             else fmt_ci(r$pct, r$pct_low, r$pct_high, 1),
                 `Percent per domain IQR` = if (h %in% c("H1", "H2", "H3")) fmt(r$pct_iqr, 1) else "",
                 `pp [95% CI]` = if (h == "C1") sprintf("(a) %s; (b) %s", fmt_ci(b$C1a$pp, b$C1a$pp_low, b$C1a$pp_high, 2), fmt_ci(b$C1b$pp, b$C1b$pp_low, b$C1b$pp_high, 2))
                                 else fmt_ci(r$pp, r$pp_low, r$pp_high, 2),
                 `Reference share` = if (h == "C1") sprintf("(a) %s; (b) %s", fmt(b$C1a$pp_ref), fmt(b$C1b$pp_ref)) else fmt(r$pp_ref),
                 `Decisive p (one-sided)` = fmt_p(p1[[h]]), `Decisive test` = ptype[[h]], `Holm p` = fmt_p(holm[[h]]),
                 Verdict = verdict[[c(H1 = "H1", H2 = "H2", H3 = "H3", H4a = "H4a", H4bi = "H4b", C1 = "C1")[[h]]]])
    }))
    write_tab(conf, "tab-s7-confirmatory", title = "Confirmatory tests (pre-analysis plan pap-v1.1, part B)", dir = dirs$tables,
      notes = paste("Poisson pseudo-maximum likelihood (fixest::fepois) on the category count with log(denominator) as offset; coefficient = change in the log expected share.",
                    "H1: n_parent / n_obs; H2: n_local / n_geo; H3: n_local_parent / n_local; all with IJV x year fixed effects; cells IJV x domain x year (98 domains), hire years 2010-2025, at least 5 employees on 30 June, positive denominator.",
                    "H1 and H3: IJVs with at least one parent in Revelio; H2: all of core_main. Intervals two-way clustered by IJV and domain (t, G-1 df); IJV-clustered intervals beside them; decisive p from 999 permutations of the score rows over domains.",
                    "H4a: n_local / n_geo; H4b (i): n_local_indep / n_geo, IJVs with a host-country parent; both with IJV x domain, domain x year and IJV x year fixed effects on the domain-b panel (REG_B, 22 broad-list codes), S13 sample (exposed and control IJVs with a parent in Revelio), anticipation 2016-2020 as its own term; intervals clustered by dyad; decisive p from the cluster score bootstrap by dyad with the null imposed (9,999 Rademacher draws).",
                    "C1: IJV x level x year, IJV x level and level x year fixed effects, (a) n_local / n_geo, (b) n_intl_parent_home / n_geo; p_C1 = max of the one-sided bootstrap p-values.",
                    "Percent change = 100 (exp(b) - 1) per occupation SD (static) or for the treated cells (shock); pp = percentage points at the reference share (static: denominator-weighted mean share of the cells used; H4: exposed REG_B cells 2010-2015; C1: exposed cells 2010-2015). Holm over the six family members."))

    samp <- rbindlist(lapply(list(b$H1, b$H2, b$H3, copy(trow(st$base$H3, "CDN"))[, id := "H3 (cd_nohost row)"], b$H4a, b$H4bi, b$H4bii, b$C1a, b$C1b, trow(lv$base, "CR")), function(r)
      data.table(Test = r$id, `Cells given` = fmt_n(r$cells_given), `Zero denominator` = fmt_n(r$cells_zero_den), `Cells used` = fmt_n(r$cells_used),
                 `Removed (all-zero FE groups)` = fmt_n(r$cells_removed), IJVs = fmt_n(r$ijvs), `IJV-years` = fmt_n(r$ijv_years), Groups = fmt_n(r$groups),
                 `Dyads` = fmt_n(r$clusters_dyad), `Exposed IJVs (dyads)` = if (!is.null(r$exposed_ijvs) && !is.na(r$exposed_ijvs)) sprintf("%s (%s)", fmt_n(r$exposed_ijvs), fmt_n(r$exposed_clusters)) else "",
                 `Exposed REG_B IJVs both periods (pairs)` = if (!is.null(r$exposed_reg_ijvs_both) && !is.na(r$exposed_reg_ijvs_both)) sprintf("%s (%s)", fmt_n(r$exposed_reg_ijvs_both), fmt_n(r$exposed_reg_pairs_both)) else "",
                 `Mean share` = fmt(r$mean_share), `Within IJV-year variance share` = if (!is.null(r$within_iy_var)) fmt(r$within_iy_var) else "")), fill = TRUE)
    write_tab(samp, "tab-s7-samples", title = "Estimation samples of the baseline models", dir = dirs$tables,
      notes = "Cells given: cells meeting the period (2010-2025), cell (at least 5 employees) and sample rules; zero denominator: cells without information under the offset; removed: cells of fixed-effect groups with an all-zero outcome, dropped by fepois. Mean share: sum of the outcome over the sum of the denominator in the cells used. Within IJV-year variance share: share of the variance of the cell share that lies within the IJV-year. Counts only; no IJV is identified.")

    core_tab <- rbindlist(c(
      lapply(c("H1", "H2", "H3"), function(h) { cr <- st$core[[h]][term == S[[h]]$term]
        data.table(Test = h, Variant = cr$variant, Estimator = cr$estimator, Estimate = fmt(cr$estimate),
                   `95% CI` = sprintf("[%s, %s]", fmt(cr$ci_low_twoway), fmt(cr$ci_high_twoway)), `AME or pp` = fmt(fifelse(cr$estimator == "frac", cr$ame_pp, cr$pp), 2),
                   `Cells used` = fmt_n(cr$cells_used), `Same sign as baseline` = sgn(cr$estimate) == sgn(b[[h]]$estimate)) }),
      lapply(c("H4a", "H4bi"), function(h) { cr <- sh$core[[h]][term == "EPR"]
        data.table(Test = sid[[h]], Variant = cr$variant, Estimator = cr$estimator, Estimate = fmt(cr$estimate),
                   `95% CI` = sprintf("[%s, %s]", fmt(cr$ci_low_dyad), fmt(cr$ci_high_dyad)), `AME or pp` = fmt(fifelse(cr$estimator == "frac", cr$ame_pp, cr$pp), 2),
                   `Cells used` = fmt_n(cr$cells_used), `Same sign as baseline` = sgn(cr$estimate) == sgn(b[[h]]$estimate)) }),
      lapply(c("C1a", "C1b"), function(h) { cr <- c1$core[[h]][term == "SH"]
        data.table(Test = S[[h]]$id, Variant = cr$variant, Estimator = cr$estimator, Estimate = fmt(cr$estimate),
                   `95% CI` = sprintf("[%s, %s]", fmt(cr$ci_low_dyad), fmt(cr$ci_high_dyad)), `AME or pp` = fmt(fifelse(cr$estimator == "frac", cr$ame_pp, cr$pp), 2),
                   `Cells used` = fmt_n(cr$cells_used), `Same sign as baseline` = sgn(cr$estimate) == sgn(b[[h]]$estimate)) }),
      list(data.table(Test = "C1 (a)", Variant = paste("level-specific:", c1$core$levels$level), Estimator = "pois", Estimate = fmt(c1$core$levels$estimate),
                      `95% CI` = sprintf("[%s, %s]", fmt(c1$core$levels$ci_low_dyad), fmt(c1$core$levels$ci_high_dyad)), `AME or pp` = "",
                      `Cells used` = fmt_n(c1$core$levels$cells_used), `Same sign as baseline` = c1$core$levels$estimate > 0))), fill = TRUE)
    write_tab(core_tab, "tab-s7-core-checks", title = "Core checks (part B, section 3)", dir = dirs$tables,
      notes = "Each row re-estimates the decisive term under one core check. pois: Poisson with offset; frac: fractional logit (feglm, quasibinomial logit, weights = denominator; AME in percentage points by prediction); lin and linu: linear model of the share, weighted by the denominator and unweighted (coefficient x 100 = pp). Static: two-way (IJV, domain) clustered intervals; H4 and C1: dyad-clustered. The narrow-list row re-estimates H4 on the domain panel with the 16-code REG domain (reading: after the switch to the broad list the narrow list is the alternative list of core check (c)). Pre-trend rows in tab-s7-event-study.")

    ev <- function(h, e) { cp <- e$coef_pool; cs <- e$coef_sep
      rbind(data.table(Test = h, Model = "pooled lead (display, decisive pre-test)", Term = cp$term, Estimate = fmt(cp$estimate), `95% CI (dyad)` = sprintf("[%s, %s]", fmt(cp$ci_low), fmt(cp$ci_high))),
            data.table(Test = h, Model = "separate leads (reported)", Term = cs$term[cs$term %in% paste0("T", 2010:2012)], Estimate = fmt(cs$estimate[cs$term %in% paste0("T", 2010:2012)]),
                       `95% CI (dyad)` = sprintf("[%s, %s]", fmt(cs$ci_low), fmt(cs$ci_high))[cs$term %in% paste0("T", 2010:2012)])) }
    evt <- rbind(ev("H4a", sh$es$H4a), ev("H4b (i)", sh$es$H4bi), ev("C1 (a)", c1$es$C1a), ev("C1 (b)", c1$es$C1b))
    evt[, Term := sub("^L1012$", "lead 2010-2012", sub("^T", "", Term))]
    write_tab(evt, "tab-s7-event-study", title = "Event-study coefficients (reference 2013-2015)", dir = dirs$tables,
      notes = "Poisson with offset; H4: treat = exposed x REG_B with IJV x domain, domain x year and IJV x year fixed effects; C1: treat = exposed on the level panel with IJV x level and level x year fixed effects. One coefficient per year 2016-2025; the leads 2010-2012 are pooled for display because fewer than 25 exposed REG_B cells have a positive denominator in each of these years (display rule, PI 2026-11-25). Intervals clustered by dyad.")
    pt <- rbindlist(lapply(list(`H4a` = sh$es$H4a, `H4b (i)` = sh$es$H4bi, `C1 (a)` = c1$es$C1a, `C1 (b)` = c1$es$C1b), function(e)
      data.table(`Pooled lead` = fmt(e$lead_est), `Bootstrap p (two-sided)` = fmt_p(e$lead_p2_boot), `Rule (p >= 0.10)` = ifelse(e$pretrend_pass, "pass", "fail"),
                 `Wald p, three leads (dyad)` = fmt_p(e$wald_p), `Slope 2010-2015 [95% CI]` = fmt_ci(e$slope$estimate, e$slope$ci_low, e$slope$ci_high),
                 `Trend per year detectable with 80% power` = fmt(e$delta80), `Implied bias in the estimate` = fmt(e$bias80),
                 `Trend-adjusted estimate [95% CI]` = fmt_ci(e$trend_adj$estimate, e$trend_adj$ci_low, e$trend_adj$ci_high),
                 `Trend-adjusted bootstrap p (one-sided)` = fmt_p(e$trend_adj$p_boot_pos))), idcol = "Test")
    write_tab(pt, "tab-s7-pretrend", title = "Pre-trend rule (part B, section 2) and trend-adjusted estimates", dir = dirs$tables,
      notes = "Pre-trend rule: pooled 2010-2012 lead against 2013-2015, two-sided p from the cluster score bootstrap by dyad with the null imposed (9,999 draws); fail if p < 0.10. Wald test of the separate leads and the 2010-2015 linear slope are reported, not deciding. Detectable trend: the linear trend per year that the pooled test detects with 80 percent power ((z_0.95 + z_0.80) x SE / 3); implied bias = 10.5 x trend (roth2022pretest). Trend-adjusted: linear differential trend identified on 2010-2015, extrapolated; estimate = mean 2021-2025 deviation. For C1 the trend term and contrasts use treat = exposed.")
    if (!is.null(sh$honest)) {
      hd <- sh$honest
      ht <- rbind(data.table(Restriction = "none (original CI)", Parameter = "", `Lower bound` = fmt(hd$original$lb), `Upper bound` = fmt(hd$original$ub)),
                  data.table(Restriction = "relative magnitudes", Parameter = paste("M-bar =", hd$rm$Mbar), `Lower bound` = fmt(hd$rm$lb), `Upper bound` = fmt(hd$rm$ub)),
                  data.table(Restriction = "smoothness", Parameter = paste("M =", hd$sd$M), `Lower bound` = fmt(hd$sd$lb), `Upper bound` = fmt(hd$sd$ub)))
      write_tab(ht, "tab-s7-honestdid", title = "H4a: sensitivity to violations of parallel trends (HonestDiD)", dir = dirs$tables,
        notes = "Target: mean of the 2021-2025 event-study coefficients of the pooled-lead model (log scale). One pre-period (2010-2012 against 2013-2015) and ten later periods (2016-2025); covariance from the cluster score bootstrap by dyad (9,999 Rademacher draws). Relative magnitudes with M-bar = 1 decide causal wording (PI, 2026-11-25); 95 percent robust confidence sets (rambachan2023more).")
    }
    sepn <- function(r) if (isTRUE(r$separated) || (!is.na(r$estimate) && abs(r$estimate) > 10 && isTRUE(r$events_term1 >= 0)))
      sprintf("; separation: the estimate is not finite (%s outcome events in the treated cells); the score-bootstrap test remains valid", fmt_n(r$events_term1)) else ""
    sec <- rbindlist(list(
      data.table(Result = "H3: slope without a host-country parent (cd_nohost)", Estimate = fmt_ci(trow(st$base$H3, "CDN")$estimate, trow(st$base$H3, "CDN")$ci_low_twoway, trow(st$base$H3, "CDN")$ci_high_twoway),
                 p = sprintf("two-way p (two-sided) %s", fmt_p(trow(st$base$H3, "CDN")$p2_twoway))),
      data.table(Result = "H3 boundary: cd_nohost - cd_host (predicted negative)", Estimate = fmt_ci(st$h3b$estimate, st$h3b$ci_low_twoway, st$h3b$ci_high_twoway),
                 p = sprintf("score bootstrap by IJV (one-sided) %s; two-way %s; IJV %s; no-host IJVs with a positive outcome: %s (%s)", fmt_p(st$h3b_boot$p_neg), fmt_p(st$h3b$p1_twoway), fmt_p(st$h3b$p1_ijv),
                             fmt_n(st$h3b_nohost_ijvs_pos), ifelse(st$h3b_boot_decisive, "below 50: bootstrap decides", "50 or more: clustered errors"))),
      data.table(Result = "H4b (ii): local parent-origin share among local REG_B hires", Estimate = fmt_ci(b$H4bii$estimate, b$H4bii$ci_low_dyad, b$H4bii$ci_high_dyad),
                 p = sprintf("bootstrap p (two-sided) %s; percent change %s%s", fmt_p(b$H4bii$p_boot2), fmt_ci(b$H4bii$pct, b$H4bii$pct_low, b$H4bii$pct_high, 1), sepn(b$H4bii))),
      data.table(Result = "H4a anticipation term 2016-2020", Estimate = fmt_ci(trow(sh$base$H4a, "EAR")$estimate, trow(sh$base$H4a, "EAR")$ci_low_dyad, trow(sh$base$H4a, "EAR")$ci_high_dyad),
                 p = sprintf("bootstrap p (one-sided, positive) %s", fmt_p(sh$antic$p_pos))),
      data.table(Result = "H4a with 2016-2025 as post period", Estimate = fmt_ci(sh$post16$estimate, sh$post16$ci_low_dyad, sh$post16$ci_high_dyad), p = sprintf("bootstrap p (one-sided) %s", fmt_p(sh$post16$p_boot_pos))),
      data.table(Result = "C1 (c): shock x control_linked (Rule C)", Estimate = fmt_ci(trow(c1$base$C1c, "SHCL")$estimate, trow(c1$base$C1c, "SHCL")$ci_low_dyad, trow(c1$base$C1c, "SHCL")$ci_high_dyad),
                 p = sprintf("bootstrap p (two-sided) %s; control-linked IJVs %s in %s pairs%s", fmt_p(trow(c1$base$C1c, "SHCL")$p_boot2), fmt_n(c1$control_linked$ijvs), fmt_n(c1$control_linked$pairs), sepn(trow(c1$base$C1c, "SHCL")))),
      data.table(Result = "C1 (c): shock x uk_host", Estimate = fmt_ci(trow(c1$base$C1c, "SHUK")$estimate, trow(c1$base$C1c, "SHUK")$ci_low_dyad, trow(c1$base$C1c, "SHUK")$ci_high_dyad), p = sprintf("dyad p (two-sided) %s", fmt_p(trow(c1$base$C1c, "SHUK")$p2_dyad))),
      data.table(Result = "C1, Rule L: shock and shock x uk_host without control_linked", Estimate = sprintf("%s; %s", fmt_ci(trow(c1$base$C1c_ruleL, "SH")$estimate, trow(c1$base$C1c_ruleL, "SH")$ci_low_dyad, trow(c1$base$C1c_ruleL, "SH")$ci_high_dyad),
                                                                                                     fmt_ci(trow(c1$base$C1c_ruleL, "SHUK")$estimate, trow(c1$base$C1c_ruleL, "SHUK")$ci_low_dyad, trow(c1$base$C1c_ruleL, "SHUK")$ci_high_dyad)), p = "dyad-clustered intervals")), fill = TRUE)
    write_tab(sec, "tab-s7-secondary", title = "Secondary results (not in the Holm family, no support label)", dir = dirs$tables,
      notes = "Poisson with offset as in the confirmatory blocks; 95 percent intervals two-way (IJV, domain) for H3, by dyad for H4 and C1. H3 boundary reparameterized so that the reported coefficient is the slope in IJVs without a host-country parent minus the slope with one. H4b (ii): domain x year and IJV x year fixed effects with exposed x REG_B as a regressor (plan, H4b block). C1 (c): UK-hosted exposed IJVs with an EU, EEA or Swiss stake above 50 percent (Rule C) against other exposed IJVs.")
    lr <- lv$base
    write_tab(data.table(Term = "coord_role (executive, middle management vs professional, operational)", Estimate = fmt_ci(lr$estimate, lr$ci_low_ijv, lr$ci_high_ijv),
                         `Percent change` = fmt_ci(lr$pct, lr$pct_low, lr$pct_high, 1), `pp at mean share` = fmt(lr$pp, 2), `Cells used` = fmt_n(lr$cells_used), IJVs = fmt_n(lr$ijvs)),
              "tab-s7-h1-levels-exploratory", title = "H1, levels part (exploratory)", dir = dirs$tables,
              notes = "Exploratory (pre-analysis plan rules, decision 7). Poisson, n_parent with offset log(n_obs), IJV x year fixed effects, IJV x level x year cells (level mapping a), hire years 2010-2025, at least 5 employees, IJVs with a parent in Revelio; intervals clustered by IJV. No permutation test, no multiple-testing adjustment, no support classification. coord_role cannot be separated from other senior-junior differences, such as longer prior careers.")

    # ---------------- figures ----------------
    library(ggplot2)
    es_plot <- function(e, title) {
      cp <- e$coef_pool
      d <- rbind(data.table(x = 2011, est = cp[term == "L1012"]$estimate, lo = cp[term == "L1012"]$ci_low, hi = cp[term == "L1012"]$ci_high, kind = "pooled lead 2010-2012"),
                 data.table(x = 2014, est = 0, lo = 0, hi = 0, kind = "reference 2013-2015"),
                 data.table(x = as.integer(sub("^T", "", cp$term[grepl("^T20", cp$term)])), est = cp[grepl("^T20", term)]$estimate,
                            lo = cp[grepl("^T20", term)]$ci_low, hi = cp[grepl("^T20", term)]$ci_high, kind = "year"))
      ggplot(d, aes(x, est)) + geom_hline(yintercept = 0, linetype = 2, colour = "grey50") +
        annotate("rect", xmin = 2015.5, xmax = 2020.5, ymin = -Inf, ymax = Inf, alpha = 0.08) +
        geom_vline(xintercept = 2020.5, colour = "grey40") + geom_pointrange(aes(ymin = lo, ymax = hi, shape = kind)) +
        scale_x_continuous(breaks = c(2011, 2014, 2016:2025), labels = c("2010-12", "2013-15", 2016:2025)) +
        labs(x = NULL, y = "Coefficient (log share), 95% CI by dyad", shape = NULL, title = title) +
        theme_minimal(base_size = 10) + theme(legend.position = "bottom", axis.text.x = element_text(angle = 45, hjust = 1))
    }
    save_fig(es_plot(sh$es$H4a, "H4a: local share of hires, exposed x REG_B (anticipation 2016-2020 shaded)"), "fig-s7-event-study-h4a", dirs$figures)
    save_fig(es_plot(sh$es$H4bi, "H4b (i): independent local hires, exposed x REG_B"), "fig-s7-event-study-h4bi", dirs$figures)
    save_fig(es_plot(c1$es$C1a, "C1 (a): local share of hires, exposed IJVs (level panel)"), "fig-s7-event-study-c1a", dirs$figures)
    save_fig(es_plot(c1$es$C1b, "C1 (b): international parent-origin hires from a parent's home country"), "fig-s7-event-study-c1b", dirs$figures)
    if (!is.null(sh$honest)) {
      g <- ggplot(sh$honest$rm, aes(Mbar, ymin = lb, ymax = ub)) + geom_errorbar(width = 0.08) + geom_hline(yintercept = 0, linetype = 2) +
        geom_vline(xintercept = 1, colour = "grey60") + labs(x = "M-bar (relative magnitudes)", y = "95% robust CI, mean 2021-2025 effect (log share)",
                                                           title = "H4a: HonestDiD relative-magnitude bounds") + theme_minimal(base_size = 10)
      save_fig(g, "fig-s7-honestdid-h4a", dirs$figures, h = 4)
    }
    cs <- rbindlist(lapply(c("H1", "H2", "H3"), function(h) { r <- b[[h]]; data.table(test = h, est = r$estimate, lo2 = r$ci_low_twoway, hi2 = r$ci_high_twoway, lo1 = r$ci_low_ijv, hi1 = r$ci_high_ijv) }))
    g <- ggplot(cs, aes(y = factor(test, levels = rev(c("H1", "H2", "H3"))), x = est)) + geom_vline(xintercept = 0, linetype = 2) +
      geom_errorbar(aes(xmin = lo2, xmax = hi2), width = 0.15, orientation = "y") + geom_errorbar(aes(xmin = lo1, xmax = hi1), width = 0.3, colour = "grey55", orientation = "y") + geom_point() +
      labs(y = NULL, x = "Poisson coefficient per occupation SD (black: two-way CI; grey: IJV-clustered CI)", title = "Static tests: H1 coord_dependence, H2 local_embeddedness, H3 cd_host") +
      theme_minimal(base_size = 10)
    save_fig(g, "fig-s7-static-coefficients", dirs$figures, h = 3)

    # ---------------- synthetic recovery report ----------------
    if (world != "real") {
      pl <- attr(ctx$load(world, character(0)), "planted")
      got <- rbindlist(list(
        data.table(test = "H1", est = b$H1$estimate, se = b$H1$se_twoway, p = p1[["H1"]]),
        data.table(test = "H2", est = b$H2$estimate, se = b$H2$se_twoway, p = p1[["H2"]]),
        data.table(test = "H3", est = b$H3$estimate, se = b$H3$se_twoway, p = p1[["H3"]]),
        data.table(test = "H3 no host parent", est = trow(st$base$H3, "CDN")$estimate, se = trow(st$base$H3, "CDN")$se_twoway, p = NA_real_),
        data.table(test = "H4a", est = b$H4a$estimate, se = b$H4a$se_dyad, p = p1[["H4a"]]),
        data.table(test = "H4b (i)", est = b$H4bi$estimate, se = b$H4bi$se_dyad, p = p1[["H4bi"]]),
        data.table(test = "H4b (ii)", est = b$H4bii$estimate, se = b$H4bii$se_dyad, p = b$H4bii$p_boot2),
        data.table(test = "C1 (a)", est = b$C1a$estimate, se = b$C1a$se_dyad, p = b$C1a$p_boot_pos),
        data.table(test = "C1 (b)", est = b$C1b$estimate, se = b$C1b$se_dyad, p = b$C1b$p_boot_neg),
        data.table(test = "H1 levels", est = lv$base$estimate, se = lv$base$se_ijv, p = lv$base$p1_ijv)))
      rec <- pl[got, on = "test"]
      sep <- c(H4a = isTRUE(b$H4a$separated), `H4b (i)` = isTRUE(b$H4bi$separated), `H4b (ii)` = isTRUE(b$H4bii$separated))
      rec[, separated := test %in% names(sep)[sep]]
      rec[, z := (est - planted) / se][, recovered := fifelse(separated, NA, abs(z) < 4)]
      rec[separated == TRUE, note := paste(note, "| separated: no outcome event in the treated cells, coefficient not identified")]
      rec[, detected := fifelse(planted != 0, p < 0.05, NA)]
      saveRDS(rec, file.path(dirs$rds, "recovery.rds"))
      fe_rec <- file.path(ctx$dirs("effect")$rds, "recovery.rds")
      paired <- if (world == "null" && file.exists(fe_rec)) {
        re <- readRDS(fe_rec)[, .(test, planted_effect = planted, est_effect = est)]
        pr <- re[rec[, .(test, est_null = est)], on = "test"][, diff := est_effect - est_null]
        c("## Paired check (same seed, so the same domain and pair random effects in both worlds)", "",
          "The two worlds share every random draw except the planted effects, so the difference of the two estimates isolates the planted effect.", "",
          knitr::kable(pr, format = "pipe", digits = 3), "")
      } else character(0)
      ok <- all(rec$recovered, na.rm = TRUE) && (world == "null" || all(rec[planted != 0 & test != "H1 levels", detected]))
      out <- c(sprintf("# Stage 7 recovery check, %s world (simulated data only)", world), "",
               "**Simulated data only. Nothing in this file is a result about IJVs.** Generator: `code/R/tests/synthetic_stage7_panels.R` (stage 5 generator plus a level panel); estimation code: `code/R/04_estimate.R synthetic` with `code/R/functions/estimation.R`, the same code path as the real run.", "",
               sprintf("Built %s; B = %d permutations, %d bootstrap draws (reduced for the simulation); share of capped local-share draws %.3f.", format(Sys.time(), "%Y-%m-%d %H:%M"), ctx$B_perm, ctx$B_boot,
                       readRDS(file.path(dirs$rds, "synthetic-panels.rds"))$capped), "",
               "Recovered: |estimate - planted| < 4 SE (two-way SE for the static tests, which understate the sampling SD by 20 to 43 percent in the stage 5 simulation; dyad SE for the shock tests). Detected: decisive p < 0.05 where an effect is planted.", "",
               knitr::kable(rec[, .(test, planted, est, se, z, p = signif(p, 3), recovered, detected, note)], format = "pipe", digits = 3), "",
               sprintf("Holm family: %s. Classifications: %s.", paste(sprintf("%s %.3f", names(holm), holm), collapse = ", "), paste(sprintf("%s = %s", names(verdict), verdict), collapse = "; ")), "",
               sprintf("Pre-trend rule (H4a): pooled lead %.3f, bootstrap p %.3f (%s). HonestDiD M-bar = 1 excludes zero: %s.", sh$es$H4a$lead_est, sh$es$H4a$lead_p2_boot,
                       ifelse(sh$es$H4a$pretrend_pass, "pass", "fail"), isTRUE(sh$honest$rm1_excludes_zero)), "",
               paired, sprintf("Overall: %s", ifelse(ok, "PASS", "FAIL")))
      writeLines(out, file.path(dirs$tables, sprintf("recovery-%s.md", world)))
      say("recovery %s: %s", world, ifelse(ok, "PASS", "FAIL")); print(rec[, .(test, planted, est = round(est, 3), se = round(se, 3), z = round(z, 2), p = signif(p, 3), recovered, detected)])
    }
    say("final done: %s", paste(sprintf("%s=%s", names(verdict), verdict), collapse = "; "))
  }
}
