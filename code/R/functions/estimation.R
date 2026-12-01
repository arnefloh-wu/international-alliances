# estimation.R
# Stage 7 model library for the pre-analysis plan pap-v1.0 / pap-v1.1
# (reviews/gate-5-pre-analysis-plan.md, part B, with the 2026-12-01 rows of
# docs/decisions.md). Used by code/R/04_estimate.R (baseline, core checks,
# event study, inference, classification) and code/R/05_robustness.R
# (robustness set, part B section 5). The models of the stage 5 simulation
# (code/R/functions/simulate_domain_panel.R) are the template: same formulas,
# fixed effects, offsets and inference; this file generalizes them so that
# every robustness variant runs through one code path.
#
# Conventions
# - A model is a "spec" (list): id, type (static | shock | level | levelstatic),
#   panel key, outcome y, denominator den (Poisson offset log(den)), generic
#   right-hand-side names, test term, fixed effects, sample, direction.
# - Generic columns built by prep(): Y, DEN, G (the grain: domain, fn,
#   role_k50, level or seniority), CD/LE (scores), HP (host-country parent),
#   CDH = CD x HP, CDN = CD x (1 - HP); TR (treated IJV), P (post), A
#   (anticipation window), REGV (regulatory domain or its continuous
#   stand-in), EPR = TR P REGV, EAR = TR A REGV, TRR = TR REGV; SH = TR P,
#   AN = TR A (level panel), and named extra columns.
# - Fixed effects are written with G for the grain: "ijv_id^year" (static),
#   "ijv_id^G + G^year + ijv_id^year" (H4), "ijv_id^G + G^year" (C1).
# - Geographic models use n_geo as denominator and offset (gate 6, reading 3;
#   docs/decisions.md 2026-12-01).
# Needs data.table, fixest, modelsummary, knitr (code/R/00_setup.R).

H4_FE <- "ijv_id^G + G^year + ijv_id^year"
C1_FE <- "ijv_id^G + G^year"
ST_FE <- "ijv_id^year"
PANEL_FILES <- c(dom = "panel-ijv-domain-year-v2.parquet", domb = "panel-ijv-domain-b-year-v2.parquet",
                 lev = "panel-ijv-level-year-v2.parquet", levb = "panel-ijv-level-b-year-v2.parquet",
                 sen = "panel-ijv-seniority-year-v2.parquet", fn = "panel-ijv-function-year-v2.parquet",
                 r50 = "panel-ijv-role50-year-v2.parquet")
GRAIN <- c(dom = "domain", domb = "domain", lev = "level", levb = "level", sen = "seniority", fn = "fn", r50 = "role_k50")

say <- function(...) message(format(Sys.time(), "%H:%M:%S"), " ", sprintf(...))
q_ <- function(x) suppressMessages(suppressWarnings(x))
fmt <- function(x, d = 3) ifelse(is.na(x), "", formatC(x, format = "f", digits = d, big.mark = ","))
fmt_ci <- function(b, lo, hi, d = 3) ifelse(is.na(b), "", sprintf("%s [%s, %s]", fmt(b, d), fmt(lo, d), fmt(hi, d)))
fmt_p <- function(p) ifelse(is.na(p), "", ifelse(p < 0.001, "<0.001", formatC(p, format = "f", digits = 3)))
fmt_n <- function(x) ifelse(is.na(x), "", formatC(x, format = "d", big.mark = ","))

# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------

#' Read one v2 panel: rows with at least 3 employees on 30 June or at least 5 hires
#' (the loosest cell rules of robustness 4), all years (robustness 12 needs the
#' full period). Shares and unused text columns are dropped.
read_panel_v2 <- function(key, dir = paths$processed, file = NULL) {
  f <- if (is.null(file)) file.path(dir, PANEL_FILES[[key]]) else file
  if (!file.exists(f)) stop("panel missing: ", f, call. = FALSE)
  flags <- as.data.table(arrow::read_parquet(f, col_select = c("cell_emp3", "cell_hires5")))
  keep <- which(flags$cell_emp3 == 1L | flags$cell_hires5 == 1L)
  tab <- arrow::read_parquet(f, as_data_frame = FALSE)
  drop <- grep("^share_(parent|local|parent_local|not_obs|entrant|unknown)$", tab$schema$names, value = TRUE)
  tab <- tab$SelectColumns(match(setdiff(tab$schema$names, drop), tab$schema$names) - 1L)
  d <- as.data.table(tab$Take(keep - 1L))
  rm(tab); gc(verbose = FALSE)
  d
}

#' Standardize law_gov_importance across the domains of the panel (one value per domain).
add_lgi_std <- function(d) {
  u <- unique(d[, .(domain, law_gov_importance)])
  m <- mean(u$law_gov_importance, na.rm = TRUE); s <- sd(u$law_gov_importance, na.rm = TRUE)
  d[, lgi_std := (law_gov_importance - m) / s]
  d
}

# ---------------------------------------------------------------------------
# Specs (part B, section 1)
# ---------------------------------------------------------------------------

base_specs <- function() {
  S <- list()
  S$H1 <- list(id = "H1", type = "static", panel = "dom", y = "n_parent", den = "n_obs", rhs = c("CD", "LE"), term = "CD",
               fe = ST_FE, sample = "parent_in_revelio == 1", dir = 1, score_of_term = "cd")
  S$H2 <- list(id = "H2", type = "static", panel = "dom", y = "n_local", den = "n_geo", rhs = c("LE", "CD"), term = "LE",
               fe = ST_FE, sample = "TRUE", dir = 1, score_of_term = "le")
  S$H3 <- list(id = "H3", type = "static", panel = "dom", y = "n_local_parent", den = "n_local", rhs = c("CDH", "CDN", "LE"), term = "CDH",
               fe = ST_FE, sample = "parent_in_revelio == 1", dir = 1, score_of_term = "cd", ame_rows = "HP == 1")
  # H3 boundary, reparameterized: the CDN coefficient is slope(no host parent) - slope(host parent); predicted negative
  S$H3B <- list(id = "H3 boundary", type = "static", panel = "dom", y = "n_local_parent", den = "n_local", rhs = c("CDN", "CD", "LE"), term = "CDN",
                fe = ST_FE, sample = "parent_in_revelio == 1", dir = -1, score_of_term = "cd", ame_rows = "HP == 0")
  S$H4a <- list(id = "H4a", type = "shock", panel = "domb", y = "n_local", den = "n_geo", rhs = c("EPR", "EAR"), term = "EPR",
                fe = H4_FE, sample = "s13_sample == 1 & parent_in_revelio == 1", dir = 1)
  S$H4bi <- list(id = "H4b (i)", type = "shock", panel = "domb", y = "n_local_indep", den = "n_geo", rhs = c("EPR", "EAR"), term = "EPR",
                 fe = H4_FE, sample = "s13_sample == 1 & parent_in_revelio == 1 & host_parent == 1", dir = 1)
  S$H4bii <- list(id = "H4b (ii)", type = "shock", panel = "domb", y = "n_local_parent", den = "n_local", rhs = c("EPR", "EAR", "TRR"), term = "EPR",
                  fe = "G^year + ijv_id^year", sample = "s13_sample == 1 & parent_in_revelio == 1 & host_parent == 1", dir = 0)
  S$C1a <- list(id = "C1 (a)", type = "level", panel = "lev", y = "n_local", den = "n_geo", rhs = c("SH", "AN"), term = "SH",
                fe = C1_FE, sample = "s13_sample == 1 & parent_in_revelio == 1", dir = 1)
  S$C1b <- list(id = "C1 (b)", type = "level", panel = "lev", y = "n_intl_parent_home", den = "n_geo", rhs = c("SH", "AN"), term = "SH",
                fe = C1_FE, sample = "s13_sample == 1 & parent_in_revelio == 1", dir = -1)
  S$C1c <- list(id = "C1 (c)", type = "level", panel = "lev", y = "n_intl_parent_home", den = "n_geo",
                rhs = c("SH", "SHUK", "SHCL", "AN", "ANUK", "ANCL"), term = "SHCL",
                fe = C1_FE, sample = "s13_sample == 1 & parent_in_revelio == 1", dir = 0)
  S$H1L <- list(id = "H1 levels (exploratory)", type = "levelstatic", panel = "lev", y = "n_parent", den = "n_obs", rhs = "CR", term = "CR",
                fe = ST_FE, sample = "parent_in_revelio == 1", dir = 1)
  S
}

#' Share outcome of a spec, for the fractional logit and the linear models.
spec_defaults <- list(cell = "cell_emp5", suffix = "", period = "main", filter = character(0),
                      scores = list(cd = "coord_dependence", le = "local_embeddedness"), hp = "host_parent",
                      treat = "exposed", regvar = "reg", postvar = "post", anticvar = "antic_yr", extra = list(),
                      boot = 0L, boot_cluster = "dyad", variant = "baseline", vcov_main = NULL, est = "pois")

# ---------------------------------------------------------------------------
# Model data
# ---------------------------------------------------------------------------

#' Build the model data of one spec (with modifications) from the panel list D.
#' Returns list(x = data.table of generic columns, s = resolved spec, n_given, note).
prep <- function(spec, D, mods = list()) {
  s <- modifyList(modifyList(spec_defaults, spec), mods)
  d <- D[[s$panel]]
  if (is.null(d)) return(list(x = NULL, s = s, note = sprintf("panel %s not loaded", s$panel)))
  y <- paste0(s$y, s$suffix); den <- paste0(s$den, s$suffix)
  for (v in c(y, den)) if (!v %in% names(d)) return(list(x = NULL, s = s, note = sprintf("column %s not in the panel", v)))
  r <- rep(TRUE, nrow(d))
  if (s$period == "main") r <- r & d$main_period == 1L
  r <- r & if (s$cell %in% c("xi", "xl")) d[[paste0("n_emp_", s$cell)]] >= 5L else d[[s$cell]] == 1L
  r <- r & d[, eval(parse(text = s$sample))]
  for (f in s$filter) r <- r & d[, eval(parse(text = f))]
  r[is.na(r)] <- FALSE
  d <- d[r]
  G <- GRAIN[[s$panel]]
  x <- data.table(ijv_id = d$ijv_id, G = d[[G]], year = d$year, dyad = d$dyad, dyad_all = d$dyad_all, Y = d[[y]], DEN = d[[den]])
  if (s$type == "static") {
    x[, `:=`(CD = d[[s$scores$cd]], LE = d[[s$scores$le]], HP = d[[s$hp]])]
    x[, `:=`(CDH = CD * HP, CDN = CD * (1 - HP))]
  }
  if (s$type %in% c("shock", "level")) {
    x[, `:=`(TR = d[[s$treat]], P = d[[s$postvar]], A = if (is.null(s$anticvar)) 0L else d[[s$anticvar]], HP = d$host_parent)]
    x[, `:=`(SH = TR * P, AN = TR * A)]
  }
  if (s$type == "shock") {
    x[, `:=`(REGV = d[[s$regvar]], CD = d$coord_dependence, JZ = d$job_zone)]
    x[, `:=`(EPR = TR * P * REGV, EAR = TR * A * REGV, TRR = TR * REGV)]
  }
  if (s$type == "level") {
    x[, `:=`(UK = d$uk_host, CL = d$control_linked)]
    x[, `:=`(SHUK = SH * UK, SHCL = SH * CL, ANUK = AN * UK, ANCL = AN * CL)]
  }
  if (s$type == "levelstatic") x[, CR := d$coord_role]
  if (length(s$extra)) {
    env <- c(as.list(d), as.list(x))
    for (nm in names(s$extra)) set(x, j = nm, value = eval(parse(text = s$extra[[nm]]), envir = env))
  }
  n_given <- nrow(x)
  need <- unique(c("Y", "DEN", s$rhs))
  ok <- x$DEN > 0 & complete.cases(x[, ..need])
  x <- x[ok]
  list(x = x, s = s, n_given = n_given, n_zero_den = sum(!ok), note = "")
}

#' Fit one estimator to prepared data. est: pois (decisive), frac (fractional logit,
#' quasibinomial, weights = denominator), lin (linear, weighted), linu (linear, unweighted).
fit_prep <- function(pp, est = pp$s$est, rhs = pp$s$rhs, fe = pp$s$fe) {
  x <- pp$x; r <- paste(rhs, collapse = " + ")
  if (est == "pois") return(q_(fepois(as.formula(sprintf("Y ~ %s + offset(log(DEN)) | %s", r, fe)), data = x)))
  x[, SHR := Y / DEN]
  if (est == "frac") return(q_(feglm(as.formula(sprintf("SHR ~ %s | %s", r, fe)), data = x, family = quasibinomial("logit"), weights = ~DEN)))
  if (est == "lin") return(q_(feols(as.formula(sprintf("SHR ~ %s | %s", r, fe)), data = x, weights = ~DEN)))
  if (est == "linu") return(q_(feols(as.formula(sprintf("SHR ~ %s | %s", r, fe)), data = x)))
  stop("unknown estimator ", est)
}

vcovs_for <- function(type) switch(type,
  static = list(twoway = ~ijv_id + G, ijv = ~ijv_id),
  shock = list(dyad = ~dyad, ijv = ~ijv_id),
  level = list(dyad = ~dyad, ijv = ~ijv_id),
  levelstatic = list(ijv = ~ijv_id))

#' Inference for one term under one vcov: t with G - 1 degrees of freedom.
term_inf <- function(m, term, vc, dir = 1) {
  s <- tryCatch(summary(m, vcov = vc), error = function(e) NULL)
  if (is.null(s) || !term %in% names(coef(s))) return(data.table(estimate = NA_real_, se = NA_real_, df = NA_real_, ci_low = NA_real_, ci_high = NA_real_, p1 = NA_real_, p2 = NA_real_))
  b <- coef(s)[[term]]; se <- se(s)[[term]]
  df <- tryCatch(fixest::degrees_freedom(s, "t"), error = function(e) Inf)
  tt <- b / se
  p1 <- if (dir < 0) pt(tt, df) else pt(tt, df, lower.tail = FALSE)
  data.table(estimate = b, se = se, df = df, ci_low = b - qt(0.975, df) * se, ci_high = b + qt(0.975, df) * se,
             p1 = p1, p2 = 2 * pt(abs(tt), df, lower.tail = FALSE))
}

#' IQR of a score over the groups of the grain (one value per group).
group_iqr <- function(D, panel, score) {
  d <- D[[panel]]; G <- GRAIN[[panel]]
  if (is.null(score) || !score %in% names(d)) return(NA_real_)
  u <- unique(d[, c(G, score), with = FALSE]); v <- u[[score]]
  unname(diff(quantile(v, c(0.25, 0.75), na.rm = TRUE)))
}

#' Average marginal effect (percentage points) of a nonlinear share model by prediction,
#' weighted by the denominator: continuous terms +1 (occupation SD) on ame_rows;
#' binary terms 1 -> 0 on the cells where the term is 1.
ame_pred <- function(m, x, term, ame_rows = NULL) {
  idx <- obs(m); xx <- x[idx]
  binary <- all(xx[[term]] %in% c(0, 1))
  rows <- if (binary) xx[[term]] == 1 else if (is.null(ame_rows)) rep(TRUE, nrow(xx)) else xx[, eval(parse(text = ame_rows))]
  if (!any(rows)) return(NA_real_)
  x0 <- copy(xx[rows]); x1 <- copy(x0)
  if (binary) set(x0, j = term, value = 0) else set(x1, j = term, value = x1[[term]] + 1)
  p0 <- predict(m, newdata = x0, type = "response"); p1 <- predict(m, newdata = x1, type = "response")
  100 * weighted.mean(p1 - p0, x0$DEN, na.rm = TRUE)
}

#' Summary row for one fitted model: estimate with 95 percent intervals under each vcov,
#' samples, and effect sizes. Effect sizes (plan B0.5): Poisson: percent change in the
#' share per occupation SD (100 (exp(b) - 1)) and per group IQR; percentage points at
#' the denominator-weighted mean share of the cells used (static) or at the exposed
#' baseline mean of 2010-2015 (shock models). Fractional logit: AME by prediction.
#' Linear: 100 b percentage points.
summarize_fit <- function(m, pp, est = pp$s$est, D = NULL, term = pp$s$term, label = NULL) {
  s <- pp$s; x <- pp$x
  base <- data.table(id = s$id, variant = s$variant, estimator = est, term = term, label = if (is.null(label)) term else label,
                     cells_given = pp$n_given, cells_zero_den = pp$n_zero_den)
  if (is.null(m)) return(cbind(base, note = "model failed"))
  vcs <- if (!is.null(s$vcov_main)) s$vcov_main else vcovs_for(s$type)
  dir <- if (s$dir == 0) 1 else s$dir
  inf <- lapply(names(vcs), function(v) { r <- term_inf(m, term, vcs[[v]], dir); setnames(r, paste0(names(r), "_", v)); r })
  idx <- obs(m); xu <- x[idx]
  out <- cbind(base, do.call(cbind, inf))
  b <- out[[paste0("estimate_", names(vcs)[1])]]
  out[, `:=`(estimate = b, vcov_main = names(vcs)[1], cells_used = nobs(m), cells_removed = pp$n_given - pp$n_zero_den - nobs(m),
             ijvs = uniqueN(xu$ijv_id), groups = uniqueN(xu$G), ijv_years = uniqueN(xu[, .(ijv_id, year)]),
             clusters_dyad = uniqueN(xu$dyad), mean_share = sum(xu$Y) / sum(xu$DEN))]
  if (s$type %in% c("shock", "level")) {
    trv <- if (s$type == "shock") "TRR" else "TR"
    bm <- xu[get(trv) == 1 & year <= 2015, sum(Y) / sum(DEN)]
    out[, `:=`(exposed_ijvs = uniqueN(xu[TR == 1, ijv_id]), exposed_clusters = uniqueN(xu[TR == 1, dyad]),
               control_ijvs = uniqueN(xu[TR == 0, ijv_id]), control_clusters = uniqueN(xu[TR == 0, dyad]), base_mean = bm)]
    if (s$type == "shock") {
      both <- xu[TRR == 1, .(pre = any(year %in% 2013:2015), post = any(year >= 2021)), by = .(ijv_id, dyad)][pre & post]
      out[, `:=`(exposed_reg_ijvs = uniqueN(xu[TRR == 1, ijv_id]), exposed_reg_ijvs_both = nrow(both), exposed_reg_pairs_both = uniqueN(both$dyad))]
    }
  }
  # separation check (fixest 0.14 detects separation by fixed effects only): a binary test term
  # whose cells hold no outcome event has no finite estimate (the coefficient tends to -Inf)
  # (or quasi-separation through the fixed effects, flagged when |b| > 10 on the log scale)
  if (term %in% names(xu) && all(xu[[term]] %in% c(0, 1))) out[, `:=`(events_term1 = sum(xu$Y[xu[[term]] == 1]),
                                                                       separated = sum(xu$Y[xu[[term]] == 1]) == 0 | abs(b) > 10)]
  lo <- out[[paste0("ci_low_", names(vcs)[1])]]; hi <- out[[paste0("ci_high_", names(vcs)[1])]]
  if (est == "pois") {
    iqr <- if (s$type == "static" && !is.null(D)) group_iqr(D, s$panel, s$scores[[s$score_of_term]]) else NA_real_
    ref <- if (s$type %in% c("shock", "level")) out$base_mean else out$mean_share
    out[, `:=`(pct = 100 * (exp(b) - 1), pct_low = 100 * (exp(lo) - 1), pct_high = 100 * (exp(hi) - 1), iqr = iqr,
               pct_iqr = 100 * (exp(b * iqr) - 1), pp = 100 * ref * (exp(b) - 1), pp_low = 100 * ref * (exp(lo) - 1),
               pp_high = 100 * ref * (exp(hi) - 1), pp_ref = ref)]
    out[, small := !is.na(iqr) & abs(exp(b * iqr) - 1) < 0.05]
  } else if (est == "frac") {
    out[, ame_pp := tryCatch(ame_pred(m, x, term, s$ame_rows), error = function(e) NA_real_)]
  } else {
    out[, `:=`(pp = 100 * b, pp_low = 100 * lo, pp_high = 100 * hi)]
  }
  if (s$type == "static" && est == "pois") {
    # within-IJV-year share of the variance of the cell share (skill, variance check)
    xs <- copy(xu)[, shr := Y / DEN][, m_iy := mean(shr), by = .(ijv_id, year)]
    out[, within_iy_var := xs[, var(shr - m_iy) / var(shr)]]
  }
  out
}

#' Prepare, fit and summarize one spec under one estimator; adds the score bootstrap if s$boot > 0.
run_spec <- function(spec, D, mods = list(), est = NULL, keep_model = FALSE, terms = NULL) {
  pp <- prep(spec, D, mods)
  if (is.null(est)) est <- pp$s$est
  if (is.null(pp$x) || !nrow(pp$x)) {
    r <- data.table(id = pp$s$id, variant = pp$s$variant, estimator = est, term = pp$s$term, note = if (nzchar(pp$note)) pp$note else "no cells")
    return(if (keep_model) list(row = r, model = NULL, pp = pp) else r)
  }
  m <- tryCatch(fit_prep(pp, est), error = function(e) { say("fit failed (%s, %s): %s", pp$s$id, pp$s$variant, conditionMessage(e)); NULL })
  tt <- if (is.null(terms)) pp$s$term else terms
  r <- rbindlist(lapply(tt, function(t) summarize_fit(m, pp, est, D, term = t)), fill = TRUE)
  if (!is.null(m) && est == "pois" && pp$s$boot > 0 && pp$s$type %in% c("shock", "level")) {
    sb <- tryCatch(score_boot2(pp$x, pp$s$term, setdiff(pp$s$rhs, pp$s$term), pp$s$fe, pp$s$boot_cluster, B = pp$s$boot),
                   error = function(e) { say("bootstrap failed: %s", conditionMessage(e)); NULL })
    tm <- pp$s$term; bB <- pp$s$boot
    if (!is.null(sb)) r[term == tm, `:=`(boot_B = bB, boot_T = sb$T, p_boot_pos = sb$p_pos, p_boot_neg = sb$p_neg, p_boot2 = sb$p2, boot_clusters = sb$clusters)]
  }
  if (keep_model) list(row = r, model = m, pp = pp) else r
}

# ---------------------------------------------------------------------------
# Inference: cluster score bootstrap (null imposed) and permutation over groups
# ---------------------------------------------------------------------------

#' Cluster score bootstrap with the null imposed for one coefficient of a Poisson model
#' with high-dimensional fixed effects (generalizes score_boot() of
#' simulate_domain_panel.R: one-sided p-values in both directions, chunked draws).
#' Restricted fit without `term`; the term is residualized on the fixed effects and the
#' other regressors with weights mu0; cluster sums of x_tilde (y - mu0) are sign-flipped
#' with Rademacher weights (kline2012score; roodman2019fast).
score_boot2 <- function(x, term, others, fe, cluster, B = 9999L, chunk = 500L) {
  rhs0 <- if (length(others)) paste(others, collapse = " + ") else "1"
  m0 <- q_(fepois(as.formula(sprintf("Y ~ %s + offset(log(DEN)) | %s", rhs0, fe)), data = x))
  keep <- obs(m0); d <- x[keep]; mu0 <- fitted(m0)
  fe_vars <- strsplit(gsub(" ", "", fe), "\\+")[[1]]
  fdf <- as.data.frame(lapply(fe_vars, function(f) { parts <- strsplit(f, "\\^")[[1]]; do.call(paste, c(d[, parts, with = FALSE], sep = "_")) }))
  X <- as.matrix(d[, c(term, others), with = FALSE])
  Xd <- fixest::demean(X, f = fdf, weights = mu0)
  xt <- if (length(others)) { o <- Xd[, -1, drop = FALSE]; Xd[, 1] - o %*% solve(crossprod(o * mu0, o), crossprod(o * mu0, Xd[, 1])) } else Xd[, 1]
  sc <- as.numeric(xt) * (d$Y - mu0)
  S <- tapply(sc, d[[cluster]], sum); S <- S[abs(S) > 1e-12]
  if (length(S) < 2) return(list(T = NA_real_, p_pos = NA_real_, p_neg = NA_real_, p2 = NA_real_, clusters = length(S)))
  den <- sqrt(sum(S^2)); T0 <- sum(S) / den
  ge <- 0; le <- 0; ab <- 0; done <- 0L
  while (done < B) {
    k <- min(chunk, B - done)
    W <- matrix(sample(c(-1, 1), length(S) * k, replace = TRUE), nrow = k)
    Tb <- as.numeric(W %*% S) / den
    ge <- ge + sum(Tb >= T0); le <- le + sum(Tb <= T0); ab <- ab + sum(abs(Tb) >= abs(T0)); done <- done + k
  }
  list(T = T0, p_pos = (1 + ge) / (B + 1), p_neg = (1 + le) / (B + 1), p2 = (1 + ab) / (B + 1), clusters = length(S))
}

#' Bootstrap covariance of the coefficients of a fitted Poisson model (unrestricted
#' cluster score bootstrap, Rademacher weights): beta* - beta = H^-1 sum_g w_g s_g.
#' Used for HonestDiD (PI, 2026-11-25: "cluster score bootstrap covariance").
boot_cov <- function(m, x, cluster, B = 9999L) {
  d <- x[obs(m)]; mu <- fitted(m); cn <- names(coef(m))
  fe_vars <- m$fixef_vars
  fdf <- as.data.frame(lapply(fe_vars, function(f) { parts <- strsplit(f, "\\^")[[1]]; do.call(paste, c(d[, parts, with = FALSE], sep = "_")) }))
  Xd <- fixest::demean(as.matrix(d[, cn, with = FALSE]), f = fdf, weights = mu)
  H <- crossprod(Xd * mu, Xd); Hi <- solve(H)
  Sg <- rowsum(Xd * (d$Y - mu), d[[cluster]])
  W <- matrix(sample(c(-1, 1), nrow(Sg) * B, replace = TRUE), nrow = B)
  draws <- (W %*% Sg) %*% Hi
  V <- cov(draws); dimnames(V) <- list(cn, cn)
  V
}

#' Permutation test over the groups of the grain for a static spec: the score rows
#' (CD and LE together) are reassigned across the groups present in the estimation
#' sample and the Poisson model is re-estimated (young2019channeling); one-sided
#' p = (1 + #{b* >= b}) / (B + 1) (phipson2010permutation), sign set by spec$dir.
#' perms: integer matrix (groups x B) of permutations drawn once with the plan's seed.
perm_static <- function(pp, m, perms, cl = NULL) {
  x <- pp$x[obs(m)]; s <- pp$s
  grp <- sort(unique(x$G))
  sc <- unique(x[, .(G, CD, LE)]); stopifnot(!anyDuplicated(sc$G))
  sc <- sc[match(grp, G)]
  cx <- data.table(Y = x$Y, DEN = x$DEN, IY = as.integer(factor(paste(x$ijv_id, x$year))), gi = match(x$G, grp), HP = x$HP)
  stopifnot(nrow(perms) == length(grp))
  b0 <- coef(m)[[s$term]]
  fml <- as.formula(sprintf("Y ~ %s + offset(log(DEN)) | IY", paste(s$rhs, collapse = " + ")))
  environment(fml) <- globalenv()   # keep the panel out of the serialized formula
  job <- list(cx = cx, cdv = sc$CD, lev = sc$LE, fml = fml, term = s$term)
  one <- function(ix, job) {
    cx <- job$cx
    cd <- job$cdv[ix][cx$gi]; le <- job$lev[ix][cx$gi]
    data.table::set(cx, j = "CD", value = cd); data.table::set(cx, j = "LE", value = le)
    data.table::set(cx, j = "CDH", value = cd * cx$HP); data.table::set(cx, j = "CDN", value = cd * (1 - cx$HP))
    tryCatch(coef(fixest::fepois(job$fml, data = cx, notes = FALSE, warn = FALSE))[[job$term]], error = function(e) NA_real_)
  }
  environment(one) <- globalenv()
  cols <- lapply(seq_len(ncol(perms)), function(b) perms[, b])
  bs <- if (is.null(cl)) vapply(cols, one, numeric(1), job = job) else {
    perm_job <- job; perm_one <- one
    parallel::clusterExport(cl, c("perm_job", "perm_one"), envir = environment())
    wrk <- function(ix) perm_one(ix, perm_job); environment(wrk) <- globalenv()
    unlist(parallel::parLapplyLB(cl, cols, wrk))
  }
  bs <- bs[!is.na(bs)]; B <- length(bs)
  p1 <- if (s$dir < 0) (1 + sum(bs <= b0)) / (B + 1) else (1 + sum(bs >= b0)) / (B + 1)
  list(estimate = b0, B = B, groups = length(grp), p1_perm = p1, p2_perm = (1 + sum(abs(bs) >= abs(b0))) / (B + 1), draws = bs)
}

#' PSOCK cluster with data.table and fixest loaded (single-threaded workers).
make_cl <- function(workers) {
  cl <- parallel::makeCluster(workers)
  parallel::clusterEvalQ(cl, { suppressMessages({ library(data.table); library(fixest) }); setDTthreads(1); setFixest_nthreads(1); NULL })
  cl
}

# ---------------------------------------------------------------------------
# Event study (part B, section 2)
# ---------------------------------------------------------------------------

#' Add event-time indicator columns of a base treatment column (TRR for H4, TR for C1):
#' L1012 (pooled lead), T2010-T2012 (separate leads), T2016-T2025, Z2022-Z2025 (contrasts
#' with 2021, so that EPR keeps the meaning of the mean 2021-2025 effect) and TRD
#' (treat x (year - 2015), linear differential trend).
add_es_cols <- function(x, base) {
  b <- x[[base]]
  set(x, j = "L1012", value = b * as.integer(x$year <= 2012L))
  for (y in c(2010:2012, 2016:2025)) set(x, j = paste0("T", y), value = b * as.integer(x$year == y))
  for (y in 2022:2025) set(x, j = paste0("Z", y), value = b * (as.integer(x$year == y) - as.integer(x$year == 2021L)))
  set(x, j = "TRD", value = b * (x$year - 2015))
  set(x, j = "EP", value = b * as.integer(x$year >= 2021L))
  invisible(x)
}

#' Event study of one shock spec on prepared data pp (main period). Returns pooled-lead
#' model (display and pre-trend rule), separate-lead model, the pooled-lead bootstrap
#' test, the Wald test of the three leads, the 2010-2015 slope, the trend-adjusted
#' estimate, the power of the pre-test (roth2022pretest) and the bootstrap covariance.
event_study <- function(pp, base, B = 9999L, B_cov = 9999L, cluster = "dyad") {
  x <- copy(pp$x); add_es_cols(x, base); fe <- pp$s$fe
  post_t <- paste0("T", 2016:2025)
  f_pool <- as.formula(sprintf("Y ~ L1012 + %s + offset(log(DEN)) | %s", paste(post_t, collapse = " + "), fe))
  f_sep <- as.formula(sprintf("Y ~ %s + offset(log(DEN)) | %s", paste(c(paste0("T", 2010:2012), post_t), collapse = " + "), fe))
  m_pool <- q_(fepois(f_pool, data = x)); m_sep <- q_(fepois(f_sep, data = x))
  vc <- as.formula(paste0("~", cluster))
  tab <- function(m) { ct <- coeftable(summary(m, vcov = vc)); df <- fixest::degrees_freedom(summary(m, vcov = vc), "t")
    data.table(term = rownames(ct), estimate = ct[, 1], se = ct[, 2], ci_low = ct[, 1] - qt(0.975, df) * ct[, 2], ci_high = ct[, 1] + qt(0.975, df) * ct[, 2]) }
  sb_lead <- score_boot2(x, "L1012", post_t, fe, cluster, B = B)
  w <- tryCatch(wald(m_sep, keep = "^T201[0-2]$", vcov = vc, print = FALSE), error = function(e) NULL)
  xs <- x[year <= 2015]
  m_slope <- q_(fepois(as.formula(sprintf("Y ~ TRD + offset(log(DEN)) | %s", fe)), data = xs))
  slope <- term_inf(m_slope, "TRD", vc, 1)
  # trend-adjusted estimate: linear differential trend identified on 2010-2015 (separate
  # indicators for every year from 2016), EP = mean effect 2021-2025 relative to the trend
  ta_rhs <- c("EP", paste0("Z", 2022:2025), paste0("T", 2016:2020), "TRD")
  m_ta <- q_(fepois(as.formula(sprintf("Y ~ %s + offset(log(DEN)) | %s", paste(ta_rhs, collapse = " + "), fe)), data = x))
  ta <- term_inf(m_ta, "EP", vc, 1)
  sb_ta <- score_boot2(x, "EP", setdiff(ta_rhs, "EP"), fe, cluster, B = B)
  se_lead <- se(summary(m_pool, vcov = vc))[["L1012"]]
  delta80 <- (qnorm(0.95) + qnorm(0.80)) * se_lead / 3   # lead = -3 x trend per year (mean 2011 vs mean 2014)
  V <- boot_cov(m_pool, x, cluster, B = B_cov)
  cells <- x[get(base) == 1 & DEN > 0, .N, by = year][order(year)]
  list(m_pool = m_pool, m_sep = m_sep, coef_pool = tab(m_pool), coef_sep = tab(m_sep),
       lead_est = coef(m_pool)[["L1012"]], lead_se = se_lead, lead_p2_boot = sb_lead$p2, lead_clusters = sb_lead$clusters,
       pretrend_pass = sb_lead$p2 >= 0.10,
       wald_p = if (is.null(w)) NA_real_ else w$p, wald_stat = if (is.null(w)) NA_real_ else w$stat,
       slope = slope, trend_adj = cbind(ta, p_boot_pos = sb_ta$p_pos, p_boot2 = sb_ta$p2),
       delta80 = delta80, bias80 = delta80 * 10.5, V_boot = V, treated_cells_by_year = cells)
}

#' HonestDiD sensitivity (rambachan2023more) from the pooled-lead event study: one
#' pre-period (2010-2012 vs 2013-2015), ten later periods 2016-2025, target the mean of
#' 2021-2025. Relative magnitudes over a grid of M-bar (M-bar = 1 decides causal
#' wording) and the smoothness bound over a grid of M.
honest <- function(es, mbar = c(0, 0.25, 0.5, 0.75, 1, 1.5, 2), mvec = c(0, 0.005, 0.01, 0.02, 0.04)) {
  cn <- c("L1012", paste0("T", 2016:2025))
  bh <- coef(es$m_pool)[cn]; S <- es$V_boot[cn, cn]
  l <- c(rep(0, 5), rep(0.2, 5))
  orig <- HonestDiD::constructOriginalCS(betahat = bh, sigma = S, numPrePeriods = 1, numPostPeriods = 10, l_vec = l)
  rm <- q_(HonestDiD::createSensitivityResults_relativeMagnitudes(betahat = bh, sigma = S, numPrePeriods = 1, numPostPeriods = 10, l_vec = l, Mbarvec = mbar))
  sd <- q_(HonestDiD::createSensitivityResults(betahat = bh, sigma = S, numPrePeriods = 1, numPostPeriods = 10, l_vec = l, Mvec = mvec))
  rm <- as.data.table(rm); sd <- as.data.table(sd)
  list(original = as.data.table(orig), rm = rm, sd = sd, rm1_excludes_zero = rm[Mbar == 1, lb > 0 | ub < 0])
}

# ---------------------------------------------------------------------------
# Decision rules (part B, sections 3 and 4)
# ---------------------------------------------------------------------------

#' Classification of a static or H4a test. p1: decisive one-sided p in the predicted
#' direction (unadjusted); p_holm: Holm-adjusted; p2: two-sided p of the decisive test;
#' core: named logical vector of core checks (NA counts as not holding).
classify <- function(est, dir, p1, p_holm, p2, core, h4_trend_ok = FALSE) {
  s <- sign(est) * dir; core_ok <- all(core %in% TRUE)
  if (is.na(est)) return("not estimated")
  if (s < 0 && !is.na(p2) && p2 < 0.05) return("evidence against")
  if (s > 0 && p_holm < 0.05 && core_ok) return("support")
  if (s > 0 && p_holm < 0.05) return("partial support")
  if (s > 0 && p1 < 0.05) return("partial support")
  if (isTRUE(h4_trend_ok)) return("partial support")
  "no support"
}

#' Write one table as .md (pipe table plus notes) and .tex (modelsummary::datasummary_df).
write_tab <- function(df, name, notes, title = NULL, dir) {
  df <- as.data.frame(df)
  md <- c(if (!is.null(title)) c(paste0("**", title, "**"), ""), knitr::kable(df, format = "pipe"), "", paste("Note:", notes))
  writeLines(md, file.path(dir, paste0(name, ".md")))
  old <- options(modelsummary_format_numeric_latex = "plain"); on.exit(options(old))
  tryCatch(modelsummary::datasummary_df(df, output = file.path(dir, paste0(name, ".tex")), title = title, notes = notes),
           error = function(e) say("tex for %s failed: %s", name, conditionMessage(e)))
  invisible(file.path(dir, paste0(name, c(".md", ".tex"))))
}

#' Save a ggplot as .png and .pdf.
save_fig <- function(g, name, dir, w = 7, h = 4.5) {
  ggplot2::ggsave(file.path(dir, paste0(name, ".png")), g, width = w, height = h, dpi = 200)
  ggplot2::ggsave(file.path(dir, paste0(name, ".pdf")), g, width = w, height = h)
}

# ---------------------------------------------------------------------------
# Run context shared by 04_estimate.R and 05_robustness.R
# ---------------------------------------------------------------------------

#' Mode, output folders, replication counts and a panel loader.
#' Arguments: "synthetic" (simulated twins; worlds "effect" and "null", or one of them)
#' or "real" (default); further arguments name steps.
stage7_setup <- function(args) {
  syn <- "synthetic" %in% args
  worlds <- if (syn) { w <- intersect(args, c("effect", "null")); if (length(w)) w else c("effect", "null") } else "real"
  steps <- setdiff(args, c("synthetic", "real", "effect", "null"))
  ctx <- list(syn = syn, worlds = worlds, steps = steps, seed = 20261125L,
              B_perm = if (syn) 99L else 999L, B_boot = if (syn) 999L else 9999L, B_boot_rob = if (syn) 199L else 999L,
              workers = if (syn) 6L else 12L)
  ctx$dirs <- function(world) {
    if (world == "real") list(rds = file.path(paths$interim, "stage7"), tables = paths$tables, figures = paths$figures)
    else { b <- file.path("data", "synthetic", "stage7-synthetic-2026-12-01", world)
      list(rds = file.path(paths$interim, paste0("stage7-synthetic-", world)), tables = b, figures = b) }
  }
  ctx$load <- function(world, keys) {
    if (world != "real") {
      f <- file.path(ctx$dirs(world)$rds, "synthetic-panels.rds")
      if (!file.exists(f)) {
        source("code/R/tests/synthetic_stage7_panels.R")
        sp <- synthetic_stage7_panels(world)
        dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(sp, f)
      }
      sp <- readRDS(f)
      D <- lapply(sp$D[intersect(keys, names(sp$D))], copy)   # copy(): restored tables are not over-allocated
      for (k in intersect(c("dom", "domb"), names(D))) D[[k]] <- add_lgi_std(D[[k]])
      attr(D, "planted") <- sp$planted
      return(D)
    }
    at <- as.data.table(arrow::read_parquet(file.path(paths$processed, "panel-ijv-attributes-v2.parquet"),
                                            col_select = c("ijv_id", "s13_owner_link_dropped", "s13_frame_control", "eu_stake_band")))
    D <- list()
    for (k in keys) {
      say("reading panel %s", k)
      d <- read_panel_v2(k)
      d[at, on = "ijv_id", `:=`(s13_owner_link_dropped = i.s13_owner_link_dropped, s13_frame_control = i.s13_frame_control, eu_stake_band = i.eu_stake_band)]
      if (k %in% c("dom", "domb")) d <- add_lgi_std(d)
      D[[k]] <- d
    }
    D
  }
  ctx
}
