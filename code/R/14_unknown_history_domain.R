# 14_unknown_history_domain.R
# Stage 8 preparation: descriptive tables of hires with no observed history by
# domain (pre-analysis plan, part A3, item 1; outline point 3, approved by the PI
# on 2026-12-01, docs/decisions.md, stage 8 decision 5). Descriptive only: no
# model, no test, nothing broken down by shock exposure.
#
# Input:  data/processed/panel-ijv-domain-year-v2.parquet (core_main, gate 6 v2)
# Output: manuscript/tables/tab-s7-unknown-history-coord.{md,tex}
#           hires and the shares not observed, entrant and unknown by quintile of
#           the domains' coord_dependence and local_embeddedness (manuscript)
#         manuscript/tables/tab-s7-unknown-history-domain.{md,tex}
#           the same for each of the 98 domains (online supplement)
# Sample: every hire of the main period (main_period == 1) in the domain panel,
#         no cell rule, as in the pooled count of reviews/gate-6-panel.md.
# Run:    "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/14_unknown_history_domain.R
source("code/R/00_setup.R")
require_pkgs(c("arrow", "data.table", "knitr", "modelsummary"))
source("code/R/functions/estimation.R")   # write_tab()

st <- grep("^Status:", readLines("reviews/gate-6-panel.md"), value = TRUE)[1]
if (!grepl("^Status:\\s*APPROVED", st)) stop("real_data_lock: gate 6 is not approved (", st, ")", call. = FALSE)

cols <- c("ijv_id", "domain", "year", "main_period", "n_hires", "n_not_obs", "n_entrant", "n_unknown",
          "coord_dependence", "local_embeddedness")
d <- as.data.table(arrow::read_parquet(file.path(paths$processed, "panel-ijv-domain-year-v2.parquet"), col_select = all_of(cols)))
d <- d[main_period == 1 & n_hires > 0]
stopifnot(d[, all(n_not_obs == n_entrant + n_unknown)], d[, all(n_not_obs <= n_hires)])

pct <- function(x, n) round(100 * x / n, 1)
tot <- d[, .(hires = sum(n_hires), not_obs = sum(n_not_obs), entrant = sum(n_entrant), unknown = sum(n_unknown))]
message(sprintf("main period: %s hires in %s IJVs, years %d-%d; not observed %.1f%% (entrants %.1f, unknown %.1f)",
                format(tot$hires, big.mark = ","), format(uniqueN(d$ijv_id), big.mark = ","), min(d$year), max(d$year),
                100 * tot$not_obs / tot$hires, 100 * tot$entrant / tot$hires, 100 * tot$unknown / tot$hires))

# One row per domain (scores are constant within a domain).
dom <- d[, .(coord_dependence = coord_dependence[1], local_embeddedness = local_embeddedness[1],
             hires = sum(n_hires), not_obs = sum(n_not_obs), entrant = sum(n_entrant), unknown = sum(n_unknown),
             ijvs = uniqueN(ijv_id)), by = domain]
stopifnot(!anyDuplicated(dom$domain))

# Quintiles of the domains on each score (unweighted across domains).
q5 <- function(x) cut(rank(x, ties.method = "first"), breaks = quantile(seq_along(x), probs = 0:5 / 5), include.lowest = TRUE, labels = 1:5)
by_q <- function(score, label) {
  dd <- copy(dom)[!is.na(get(score))]
  dd[, q := q5(get(score))]
  out <- dd[, .(Domains = .N, `Score, mean` = round(mean(get(score)), 2), Hires = sum(hires),
                `Not observed (%)` = pct(sum(not_obs), sum(hires)), `Entrants (%)` = pct(sum(entrant), sum(hires)),
                `Unknown (%)` = pct(sum(unknown), sum(hires))), by = q][order(q)]
  out[, Quintile := paste0(label, ", quintile ", q)][, q := NULL]
  setcolorder(out, "Quintile")
}
tq <- rbind(by_q("coord_dependence", "Coordination dependence"), by_q("local_embeddedness", "Local embeddedness"))
tq <- rbind(tq, data.table(Quintile = "All domains", Domains = nrow(dom), `Score, mean` = NA_real_, Hires = tot$hires,
                           `Not observed (%)` = pct(tot$not_obs, tot$hires), `Entrants (%)` = pct(tot$entrant, tot$hires),
                           `Unknown (%)` = pct(tot$unknown, tot$hires)))
tq[, Hires := format(Hires, big.mark = ",")]

# Hire-weighted correlation across domains, descriptive.
wcor <- function(x, y, w) { ok <- !is.na(x) & !is.na(y); stats::cov.wt(cbind(x[ok], y[ok]), wt = w[ok], cor = TRUE)$cor[1, 2] }
r_cd <- wcor(dom$coord_dependence, dom$not_obs / dom$hires, dom$hires)
r_le <- wcor(dom$local_embeddedness, dom$not_obs / dom$hires, dom$hires)
message(sprintf("hire-weighted correlation across domains of the not-observed share with coord_dependence %.3f, local_embeddedness %.3f", r_cd, r_le))

write_tab(tq, "tab-s7-unknown-history-coord", dir = paths$tables,
  title = "Hires with no observed employment history, by quintile of the domain scores",
  notes = sprintf(paste(
    "All hires of 2010 to 2025 in the domain panel (core_main), no cell rule. Hires without a domain (2.6 percent of main-period hires,",
    "gate 6) are not in the panel, so the pooled share differs slightly from the 25.9 percent over all hires.",
    "Not observed: no prior position in the three-year origin window;",
    "these hires leave every share denominator of H1 to H4. Entrants: not observed, the IJV is the first recorded job and education ended at most",
    "three years before the hire; unknown: not observed and not an entrant. Quintiles split the %d domains (97 SOC minor groups and REG) by their",
    "standardized O*NET score, unweighted. Hire-weighted correlation across domains of the not-observed share with coordination dependence %.2f,",
    "with local embeddedness %.2f. Descriptive; no test."), nrow(dom), r_cd, r_le))

# Domain table for the supplement; shares suppressed below 100 hires.
td <- dom[order(-coord_dependence)][, .(Domain = domain, `Coordination dependence` = round(coord_dependence, 2),
  `Local embeddedness` = round(local_embeddedness, 2), Hires = hires,
  `Not observed (%)` = fifelse(hires >= 100, pct(not_obs, hires), NA_real_),
  `Entrants (%)` = fifelse(hires >= 100, pct(entrant, hires), NA_real_),
  `Unknown (%)` = fifelse(hires >= 100, pct(unknown, hires), NA_real_))]
td[, Hires := format(Hires, big.mark = ",")]
write_tab(td, "tab-s7-unknown-history-domain", dir = paths$tables,
  title = "Hires with no observed employment history, by domain",
  notes = paste("All hires of 2010 to 2025 in the domain panel (core_main), no cell rule. Domains are SOC minor groups and REG, ordered by",
                "coordination dependence (standardized O*NET score). Shares are left empty for domains with fewer than 100 hires.",
                "Definitions as in the quintile table. Descriptive; no test."))
message("written: tab-s7-unknown-history-coord and tab-s7-unknown-history-domain (.md, .tex)")
