# synthetic_stage7_panels.R
# Simulated twins of the v2 panels for the stage 7 scripts (04_estimate.R and
# 05_robustness.R with the argument "synthetic"), with planted effects of known
# size ("effect" world) or none ("null" world). The domain panel comes from
# simulate_domain_panel() (stage 5 generator: the 98 O*NET domain scores as
# fixed regressors, domain random effects, pair x domain x year noise, the S13
# exposure structure of rescoring.md 4.1); this file adds every column the stage 7
# code reads (schema of data/codebook.md, "Panels (stage 6)") and a level-panel
# generator for C1 and the levels part of H1, which the stage 5 run did not have.
#
# No staffing row of the real panels is read. Inputs: the public O*NET domain score
# table (data/processed/contingency-scores-domain-v1-2026-11-25.csv). Every other
# quantity is drawn from distributions chosen here (assumptions, not estimates).
#
# Planted effects (log scale of the category share; effect world / null world):
#   H1  coord_dependence on intl parent-origin hires 0.15 (composite H1 slope about 0.14) / 0
#   H2  local_embeddedness on the local share 0.05 / 0
#   H3  coord_dependence on local parent-origin among local, host-parent IJVs 0.15 / 0;
#       no-host-parent IJVs 0 in both worlds
#   H4a exposed x post x REG on the local share 0.30 / 0; H4b (ii) channel 0 in both
#   C1  (a) exposed x post on the local share 0.10 / 0; (b) on the intl parent-origin
#       share 0.40 lower / 0 (the home-country count also falls through the local rise)
#   H1 levels coord_role on parent-origin hires 0.30 / 0

synthetic_stage7_panels <- function(world = c("effect", "null"), seed = 20261201L, n_control = 1200L, n_control_pairs = 200L) {
  world <- match.arg(world)
  source("code/R/functions/simulate_domain_panel.R", local = TRUE)
  sc_all <- fread(file.path("data", "processed", "contingency-scores-domain-v1-2026-11-25.csv"))
  dom <- domain_scores_sim()
  pairs <- s13_pairs(n_control = n_control, n_control_pairs = n_control_pairs)
  eff <- planted_domain(world, h4 = if (world == "effect") 0.30 else 0)
  p <- simulate_domain_panel(dom, pairs = pairs, eff = eff, pi_reg = 0.25, min_emp = 3L, seed = seed)
  capped <- attr(p, "capped_share"); p <- copy(p)
  set.seed(seed + 1L)
  rb <- function(n, pr) rbinom(length(n), n, pr)

  # ---- IJV attributes ----
  jv <- unique(p[, .(ijv_id, dyad, exposed, host_parent)])
  N <- nrow(jv)
  jv[, `:=`(parent_in_revelio = as.integer(runif(N) < 0.8), strategic = as.integer(runif(N) < 0.3),
            flag_jv_in_parent_family = as.integer(runif(N) < 0.1), flag_listed = as.integer(runif(N) < 0.07),
            usable_30 = as.integer(runif(N) < 0.85), owner_level = as.integer(runif(N) < 0.15),
            formed_pre2016 = as.integer(runif(N) < 0.85))]
  jv[, all_parents_in_revelio := as.integer(parent_in_revelio == 1L & runif(N) < 0.4)]
  jv[, host_parent_in_revelio := as.integer(host_parent == 1L & runif(N) < 0.6)]
  jv[, h3_sample := as.integer(host_parent == 1L & parent_in_revelio == 1L)]
  jv[, host_parent_guo := fifelse(runif(N) < 0.15, NA_integer_, host_parent)]
  jv[, uk_host := as.integer(fifelse(exposed == 1L, runif(N) < 0.45, runif(N) < 0.2))]
  jv[, gb_ie := as.integer(exposed == 1L & dyad == "GB-IE")]
  jv[, control_linked := as.integer(exposed == 1L & uk_host == 1L & runif(N) < 0.35)]
  jv[, `:=`(linked = as.integer(exposed == 1L & uk_host == 1L), exposed_no_ie = as.integer(exposed == 1L & gb_ie == 0L))]
  jv[, linked_alt := as.integer(linked == 1L & runif(N) < 0.6)]
  jv[, exposed_guo := fifelse(runif(N) < 0.15, NA_integer_, fifelse(runif(N) < 0.03, 1L - exposed, exposed))]
  jv[, s13_third_country := as.integer(exposed == 0L & runif(N) < 0.012)]
  jv[, `:=`(s13_sample = 1L - s13_third_country, s13_control = as.integer(exposed == 0L & s13_third_country == 0L),
            s13_owner_link_dropped = 0L, host_country = fifelse(uk_host == 1L, "GB", "XX"), dyad_all = dyad,
            formation_year = 2005L, formed_from2021 = 0L)]
  jv[, `:=`(rd_code_missing = as.integer(runif(N) < 0.3), rd_any_coded = as.integer(runif(N) < 0.9))]
  jv[, rd_all_coded := as.integer(rd_any_coded == 1L & rd_code_missing == 0L)]
  jv[, cov_has := runif(N) < 0.5]

  add_common <- function(x) {
    x[jv, on = "ijv_id", `:=`(parent_in_revelio = i.parent_in_revelio, strategic = i.strategic, flag_jv_in_parent_family = i.flag_jv_in_parent_family,
                             flag_listed = i.flag_listed, usable_30 = i.usable_30, owner_level = i.owner_level, formed_pre2016 = i.formed_pre2016,
                             all_parents_in_revelio = i.all_parents_in_revelio, host_parent_in_revelio = i.host_parent_in_revelio,
                             h3_sample = i.h3_sample, host_parent_guo = i.host_parent_guo, uk_host = i.uk_host, gb_ie = i.gb_ie,
                             control_linked = i.control_linked, linked = i.linked, linked_alt = i.linked_alt, exposed_no_ie = i.exposed_no_ie,
                             exposed_guo = i.exposed_guo, s13_third_country = i.s13_third_country, s13_sample = i.s13_sample,
                             s13_control = i.s13_control, s13_owner_link_dropped = i.s13_owner_link_dropped, host_country = i.host_country,
                             dyad_all = i.dyad_all, formation_year = i.formation_year, formed_from2021 = i.formed_from2021, cov_has = i.cov_has)]
    x[, `:=`(main_period = 1L, post16 = as.integer(year >= 2016L))]
    x[, `:=`(shock = exposed * post, antic = exposed * antic_yr, shock16 = exposed * post16, event_time = fifelse(exposed == 1L, year - 2021L, NA_integer_))]
    x[, coverage_ratio := fifelse(cov_has & year >= 2015L, runif(.N, 0.2, 1), NA_real_)][, cov_has := NULL]
    x[, `:=`(n_geo = n_obs, n_parent_na = 0L, n_indep_na = 0L)]
    x[, n_not_obs := n_hires - n_obs]
    x[, n_entrant := rb(n_not_obs, 0.45)][, n_unknown := n_not_obs - n_entrant]
    x[, n_entrant_e1 := rb(n_entrant, 0.85)][, n_entrant_e5 := n_entrant + rb(n_unknown, 0.05)]
    x[, `:=`(n_unknown_e1 = n_not_obs - n_entrant_e1, n_unknown_e5 = n_not_obs - n_entrant_e5)]
    x[, n_entrant_local := rb(n_entrant, 0.7)][, n_entrant_intl := rb(n_entrant - n_entrant_local, 0.9)][, n_entrant_na := n_entrant - n_entrant_local - n_entrant_intl]
    x[, n_indep := n_local_indep + n_intl_indep]
    x[, n_intl_parent_home := rb(n_intl_parent, 0.8)]
    x[, n_local_parent_hcp := fifelse(host_parent == 1L, rb(n_local_parent, 0.8), 0L)]
    x[, n_obs_unmapped := rb(n_obs, 0.18)][, share_unmapped := fifelse(n_obs > 0, n_obs_unmapped / n_obs, NA_real_)]
    base <- c("n_obs", "n_local_parent", "n_intl_parent", "n_parent_na", "n_local_indep", "n_intl_indep", "n_indep_na",
              "n_parent", "n_indep", "n_local", "n_intl", "n_geo", "n_not_obs", "n_unknown")
    for (v in base) { set(x, j = paste0(v, "_ow1"), value = x[[v]]); set(x, j = paste0(v, "_ow5"), value = x[[v]]) }
    for (v in c("n_hires", setdiff(base, "n_unknown"))) { set(x, j = paste0(v, "_xi"), value = x[[v]]); set(x, j = paste0(v, "_xl"), value = x[[v]]) }
    x[, `:=`(n_emp_xi = n_emp, n_emp_xl = n_emp)]
    x[, `:=`(cell_emp3 = as.integer(n_emp >= 3L), cell_emp5 = as.integer(n_emp >= 5L), cell_emp10 = as.integer(n_emp >= 10L), cell_hires5 = as.integer(n_hires >= 5L))]
    x[, synthetic := TRUE]
    x
  }

  # ---- domain panel ----
  p <- add_common(p)
  sc <- sc_all[, .(domain, local_embeddedness_broad, coord_dependence_broad, local_embeddedness_lv, coord_dependence_lv, law_gov_importance, score_imputed_domain = as.integer(all_imputed))]
  p[sc, on = "domain", `:=`(local_embeddedness_broad = i.local_embeddedness_broad, coord_dependence_broad = i.coord_dependence_broad,
                            local_embeddedness_lv = i.local_embeddedness_lv, coord_dependence_lv = i.coord_dependence_lv,
                            law_gov_importance = i.law_gov_importance, score_imputed_domain = i.score_imputed_domain)]
  p[, `:=`(reg_list = "narrow", reg_b = reg)]
  p[, rd_core := fifelse(runif(.N) < 0.1, NA_integer_, as.integer(runif(.N) < 0.2))]
  p[, rd_ratio := fifelse(is.na(rd_core), NA_real_, rnorm(.N))]
  p[, rd_core_hcp := fifelse(host_parent == 1L, rd_core, NA_integer_)][, rd_ratio_hcp := fifelse(host_parent == 1L, rd_ratio, NA_real_)]
  p[jv, on = "ijv_id", `:=`(rd_code_missing = i.rd_code_missing, rd_any_coded = i.rd_any_coded, rd_all_coded = i.rd_all_coded)]
  domb <- copy(p)

  # ---- role50 and function grains (aggregated from the domain panel) ----
  r50 <- copy(p); setnames(r50, "domain", "role_k50")
  r50[, `:=`(coord_dependence_rater = 3 + 0.8 * coord_dependence + rnorm(1, 0, 0.1), local_embeddedness_rater = 3 + 0.8 * local_embeddedness + rnorm(1, 0, 0.1)), by = role_k50]
  cnt <- grep("^n_", names(p), value = TRUE)
  fnp <- p[, c(lapply(.SD, sum)), by = .(ijv_id, fn = substr(domain, 1, 2), year), .SDcols = cnt]
  ijvcols <- setdiff(names(p), c(cnt, "domain", "local_embeddedness", "coord_dependence", "local_embeddedness_broad", "coord_dependence_broad",
                                  "local_embeddedness_lv", "coord_dependence_lv", "law_gov_importance", "job_zone", "score_imputed_domain", "reg", "reg_list", "reg_b",
                                  "treat_reg", "exp_post_reg", "exp_antic_reg", "cd_host", "cd_nohost", grep("^(rd_|cell_|share_)", names(p), value = TRUE)))
  iv <- unique(p[, ..ijvcols], by = c("ijv_id", "year"))
  fnp <- iv[fnp, on = c("ijv_id", "year")]
  fsc <- unique(p[, .(fn = substr(domain, 1, 2), domain, local_embeddedness, coord_dependence, local_embeddedness_broad, coord_dependence_broad,
                      local_embeddedness_lv, coord_dependence_lv, job_zone)])[, lapply(.SD, mean), by = fn, .SDcols = -c("domain")]
  fnp <- fsc[fnp, on = "fn"]
  fnp[, `:=`(cell_emp3 = as.integer(n_emp >= 3L), cell_emp5 = as.integer(n_emp >= 5L), cell_emp10 = as.integer(n_emp >= 10L), cell_hires5 = as.integer(n_hires >= 5L))]
  fnp[, share_unmapped := fifelse(n_obs > 0, n_obs_unmapped / n_obs, NA_real_)]

  # ---- level panels ----
  ea <- if (world == "effect") 0.10 else 0; eb <- if (world == "effect") -0.40 else 0; ecr <- if (world == "effect") 0.30 else 0
  lv <- data.table(level = c("executive", "middle_management", "professional", "operational"), coord_role = c(1L, 1L, 0L, 0L),
                   seniority = c(6L, 4L, 3L, 1L), emp_mu = log(c(6, 15, 30, 25)), lev_l = c(0.05, -0.05, -0.05, 0.05))   # level shifts uncorrelated with coord_role
  ji <- jv[, .(ijv_id, dyad, exposed, host_parent, p0 = runif(.N, 0.40, 0.65), u = rnorm(.N, -0.125, 0.5), size = exp(rnorm(.N, 0, 0.5)))]
  L <- CJ(ijv_id = ji$ijv_id, level = lv$level, year = 2010:2025)
  L <- ji[L, on = "ijv_id"][lv, on = "level"]
  qpt <- CJ(dyad = unique(ji$dyad), year = 2010:2025)[, `:=`(q = rnorm(.N, 0, 0.06), q2 = rnorm(.N, 0, 0.15))]
  L[qpt, on = .(dyad, year), `:=`(q = i.q, q2 = i.q2)]
  wil <- unique(L[, .(ijv_id, level)])[, `:=`(w = rnorm(.N, 0, 0.1), w2 = rnorm(.N, 0, 0.3))]
  L[wil, on = .(ijv_id, level), `:=`(w = i.w, w2 = i.w2)]
  L[, `:=`(post = as.integer(year >= 2021L), antic_yr = as.integer(year %in% 2016:2020))]
  L[, n_emp := as.integer(round(exp(emp_mu) * size * exp(rnorm(.N, 0, 0.15))))]
  L <- L[n_emp >= 3L]
  L[, n_hires := rpois(.N, 0.2 * n_emp)][, n_obs := rbinom(.N, n_hires, 0.75)]
  L[, pl := pmin(0.98, p0 * exp(lev_l + w + q + rnorm(.N, 0, 0.05) + ea * exposed * post))]
  L[, n_local := rbinom(.N, n_obs, pl)][, n_intl := n_obs - n_local]
  L[, n_intl_parent := rbinom(.N, n_intl, pmin(0.5, exp(log(0.08) + u + ecr * coord_role + w2 + q2 + rnorm(.N, 0, 0.05) + eb * exposed * post)))]
  L[, n_local_parent := rbinom(.N, n_local, pmin(0.5, exp(log(0.016) + u + ecr * coord_role + w2 + rnorm(.N, 0, 0.05))))]
  L[, `:=`(n_local_indep = n_local - n_local_parent, n_intl_indep = n_intl - n_intl_parent, n_parent = n_local_parent + n_intl_parent)]
  b_expected <- L[exposed == 1L & post == 1L, eb + mean(log(1 - pl) - log(1 - pmin(0.98, pl / exp(ea))))]
  L[, c("p0", "u", "size", "q", "q2", "w", "w2", "emp_mu", "lev_l", "pl") := NULL]
  L <- add_common(L)
  levb <- copy(L); sen <- copy(L)[, level_b := level]

  attr_planted <- data.table(
    test = c("H1", "H2", "H3", "H3 no host parent", "H4a", "H4b (i)", "H4b (ii)", "C1 (a)", "C1 (b)", "H1 levels"),
    planted = c(if (world == "effect") 0.143 else 0, eff$h2_le, eff$h3_host, 0, eff$h4_reg, eff$h4_reg, 0, ea, b_expected, ecr),
    note = c("composite of 0.15 on intl parent-origin hires (stage 5 simulation mean 0.143)", "", "", "", "",
             "close to H4a: local parent-origin hires are a small part of local hires", "planted channel 0",
             "", "planted -0.40 on intl parent-origin share plus the induced fall of the intl share", "exploratory"))
  list(D = list(dom = p, domb = domb, lev = L, levb = levb, sen = sen, fn = fnp, r50 = r50), planted = attr_planted,
       world = world, capped = capped)
}
