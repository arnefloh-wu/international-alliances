# check_panel_build.R
# Test of the stage 6 panel build on simulated data, and schema check of the
# panels against the stage 7 estimation helpers.
#
# Mode "synthetic" (default): writes the synthetic input
# (tests/synthetic_panel_build.R), runs 02_build_panel.R synthetic and
# 03_measures.R synthetic, and checks that every seeded failure is handled as
# expected (seeded-cases.csv plus frame-level checks), that the identities of
# A3 hold, that cell sums equal the hire counts, and that the domain panel
# carries every column and type of the stage 5 simulated panel
# (simulate_domain_panel()) and every variable named in the model formulas of
# code/R/functions/simulate_domain_panel.R and of the C1 block of the plan.
# Report: data/synthetic/panel-build-test-synthetic-2026-11-26.md.
#
# Mode "real": reads ONLY the parquet schemas (column names and types) of the
# real panels in data/processed/ (no row is read, nothing is estimated;
# real_data_lock) and runs the same schema comparison. Report (column names
# only): data/interim/panel-schema-check-v2-2026-12-01.md.
#
# Robustness samples. The synthetic mode also builds the synthetic sample u10
# (core_main plus three extra IJVs; 02 and 03 with "synthetic sample=u10") and
# runs 03b_listing_ciq.R synthetic, then checks the extra-sample cases X01 to X06
# (histories in the sample folder, the main folder or both; education in either;
# O*NET codes from the sample folder), that every core_main row of the sample's
# hires, attributes, IJV-year table and seven panels equals the main build, the
# IJV-level inputs set to missing for the extra IJVs, and the Capital IQ listing
# rule (also on a small constructed table). "real sample=u10" (or sample=core)
# runs the schema check on that sample's panels (report
# data/interim/panel-schema-check-v2-<sample>-2026-12-01.md).
#
# Run from the repository root:
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/tests/check_panel_build.R            # synthetic
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/tests/check_panel_build.R real       # schema of the real panels
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/tests/check_panel_build.R real sample=u10   # schema of the u10 panels

source("code/R/00_setup.R")
require_pkgs(c("arrow", "fixest"))
source("code/R/functions/panel_build.R")
source("code/R/functions/panel_ijv.R")
MODE <- if ("real" %in% commandArgs(trailingOnly = TRUE)) "real" else "synthetic"
SAMPLE <- panel_args()$sample
res <- list()
ok <- function(group, check, cond, detail = "") {
  res[[length(res) + 1L]] <<- data.table(group = group, check = check, result = if (isTRUE(cond)) "PASS" else "FAIL", detail = detail)
  cat(if (isTRUE(cond)) "PASS" else "FAIL", group, "|", check, if (nzchar(detail)) paste0("(", detail, ")") else "", "\n")
}

# Columns and types the stage 7 helpers expect (stage 5 simulated domain panel), and the
# variables named in the model formulas of the plan (B1, C1).
expected_schema <- function() {
  source("code/R/functions/simulate_domain_panel.R")
  dom <- domain_scores_sim()
  p <- simulate_domain_panel(dom, n_ijv = 60L, seed = 1L)
  setdiff(names(p), "synthetic") |> (\(n) data.table(column = n, class = vapply(p[, ..n], function(x) class(x)[1], "")))()
}
FORMULA_VARS <- list(
  domain = c("ijv_id", "domain", "year", "dyad", "n_parent", "n_obs", "n_local", "n_geo", "n_local_parent", "n_local_indep", "n_intl",
             "coord_dependence", "local_embeddedness", "cd_host", "cd_nohost", "exp_post_reg", "exp_antic_reg", "treat_reg", "reg",
             "exposed", "post", "antic_yr", "shock", "antic", "host_parent", "law_gov_importance", "job_zone", "n_emp", "n_hires",
             "n_not_obs", "n_entrant", "n_unknown", "rd_core", "rd_ratio", "rd_code_missing", "rd_core_hcp", "score_imputed_domain",
             "control_linked", "gb_ie", "s13_sample", "parent_in_revelio", "h3_sample", "flag_jv_in_parent_family", "main_period", "cell_emp5", "cell_hires5"),
  level = c("ijv_id", "level", "year", "dyad", "n_local", "n_obs", "n_geo", "n_intl", "n_intl_parent", "n_intl_indep", "n_intl_parent_home",
            "n_parent", "coord_role", "shock", "antic", "uk_host", "control_linked", "exposed", "s13_sample", "event_time", "n_emp", "main_period"))
num_like <- function(cl) cl %chin% c("integer", "numeric", "double", "int32", "int64")
compare_schema <- function(have, label, want, vars) {
  miss <- setdiff(want$column, have$column)
  ok("schema", sprintf("%s: every column of the stage 5 simulated panel is present", label), !length(miss), paste(miss, collapse = ", "))
  m <- merge(want, have, by = "column", suffixes = c("_sim", "_panel"))
  bad <- m[!(class_sim == class_panel | (num_like(class_sim) & num_like(class_panel)))]
  ok("schema", sprintf("%s: types compatible with the simulated panel", label), !nrow(bad),
     paste(sprintf("%s %s/%s", bad$column, bad$class_sim, bad$class_panel), collapse = ", "))
  mv <- setdiff(vars, have$column)
  ok("schema", sprintf("%s: every variable named in the plan's model formulas is present", label), !length(mv), paste(mv, collapse = ", "))
  ok("schema", sprintf("%s: no column named 'function'", label), !"function" %in% have$column)
}
arrow_class <- function(t) fcase(t %in% c("int32", "int64"), "integer", t == "double", "numeric", t %in% c("string", "large_string"), "character",
                                 t == "bool", "logical", default = t)
schema_of <- function(f) { s <- arrow::open_dataset(f)$schema; data.table(column = s$names, class = arrow_class(vapply(s$fields, function(x) x$type$ToString(), ""))) }

if (MODE == "synthetic") {
  R <- file.path(R.home("bin"), "Rscript")
  for (s in c("code/R/tests/synthetic_panel_build.R", "code/R/02_build_panel.R", "code/R/03_measures.R")) {
    st <- system2(R, c(s, "synthetic"), stdout = FALSE, stderr = FALSE)
    ok("run", sprintf("%s runs to the end", s), st == 0L)
  }
  for (s in c("code/R/02_build_panel.R", "code/R/03_measures.R")) {
    st <- system2(R, c(s, "synthetic", "sample=u10"), stdout = FALSE, stderr = FALSE)
    ok("run sample u10", sprintf("%s synthetic sample=u10 runs to the end", s), st == 0L)
  }
  st <- system2(R, c("code/R/03b_listing_ciq.R", "synthetic"), stdout = FALSE, stderr = FALSE)
  ok("run sample u10", "code/R/03b_listing_ciq.R synthetic runs to the end", st == 0L)
  cfg <- panel_config("synthetic")
  B <- cfg$out
  rd <- function(n) as.data.table(arrow::read_parquet(file.path(B, sprintf("panel-%s-%s.parquet", n, cfg$tag))))
  H <- rd("hires"); A <- rd("ijv-attributes")
  P <- list(domain = rd("ijv-domain-year"), domain_b = rd("ijv-domain-b-year"), level = rd("ijv-level-year"), level_b = rd("ijv-level-b-year"),
            seniority = rd("ijv-seniority-year"), fn = rd("ijv-function-year"), role50 = rd("ijv-role50-year"))
  LG <- fread(file.path(B, sprintf("panel-build-log-%s.csv", cfg$tag)), colClasses = "character")
  lg <- function(pat) as.numeric(gsub(",", "", LG[grepl(pat, step, fixed = TRUE), removed][1]))

  # Seeded people.
  E <- fread(file.path("data/synthetic/panel-build-synthetic-2026-11-26", "seeded-cases.csv"), colClasses = "character")
  for (i in seq_len(nrow(E))) {
    e <- E[i]; h <- H[user_id == as.numeric(e$user_id) & jv_bvdid == e$jv_bvdid]
    if (e$what == "n_hires_person") { got <- as.character(nrow(h)) }
    else if (e$what == "in_stock_2025") {
      sp <- as.data.table(arrow::read_parquet(cfg$spells))[user_id == as.numeric(e$user_id)]
      sp <- unique(sp, by = "position_id")[, `:=`(formation_year = 2005L, k = "x")]
      got <- as.character(nrow(stock_counts(sp, "k", 2025L)) == 1L)
    } else got <- if (nrow(h) == 1L) as.character(h[[e$what]]) else sprintf("%d hire rows", nrow(h))
    want <- if (e$value == "") NA_character_ else e$value
    got[is.na(got)] <- NA_character_
    ok(e$case, sprintf("%s = %s", e$what, ifelse(is.na(want), "NA", want)), identical(got, want), sprintf("got %s", ifelse(is.na(got), "NA", got)))
  }
  # Frame-level checks of the seeded failures.
  ok("S01 repeated position ids", "spell copies removed (log)", lg("after removing repeated position_id") == 3, "3 copies seeded: 2 for the seeded person's duplicated row, 1 extra")
  ok("S01 repeated position ids", "history copies removed (log)", LG[part == "4 Histories" & grepl("repeated", step), removed] == "2")
  ok("S02 undated only position", "pairs without a dated position dropped (log)", lg("pairs with a dated first position") == 1)
  ok("S08 hires outside 2010 to 2025", "no panel year after 2025", all(vapply(P, function(d) max(d$year) <= PANEL_END, TRUE)))
  dom41 <- P$domain[ijv_id == "SYN00001" & year == 2008L]
  ok("S08 hires outside 2010 to 2025", "the 2008 hire is in a full-period row with main_period = 0", dom41[, sum(n_hires) >= 1L & all(main_period == 0L)])
  ok("S08 hires outside 2010 to 2025", "hire before the formation year dropped (log)", lg("hire year from the formation year on") == 1)
  ok("S08 hires outside 2010 to 2025", "2026 hire dropped (log)", lg("hire year up to 2025") == 1)
  ok("S09 parent's own entity as IJV", "IJV flagged flag_jv_in_parent_family", A[ijv_id == "SYN00010", flag_jv_in_parent_family] == 1L)
  ok("S09 parent's own entity as IJV", "IJV kept in the panels", "SYN00010" %chin% P$domain$ijv_id)
  ok("S14 shared family entity", "IJV flagged flag_shared_family_entity", A[ijv_id == "SYN00004", flag_shared_family_entity] == 1L)
  ok("S07 person at two IJVs", "two hires for the person", H[user_id == 7, .N] == 2L)
  ok("S16 invalid O*NET value", "hire counted in the level panel, not in the domain panel",
     P$level[ijv_id == "SYN00002" & year == 2015L & level == "middle_management", sum(n_hires)] >= 1L &&
       sum(P$domain$n_hires) == H[!is.na(domain), .N])
  ok("S18 seniority missing", "level panel hires equal hires with a level", sum(P$level$n_hires) == H[!is.na(level), .N])
  # S13 and other IJV-level codings.
  ok("S13 coding", "exposed IJVs are 1, 2, 3, 12", setequal(A[exposed == 1L, ijv_id], sprintf("SYN%05d", c(1, 2, 3, 12))))
  ok("S13 coding", "owner-level control with a UK ultimate owner dropped (IJV 5), the other kept (IJV 6)",
     A[ijv_id == "SYN00005", s13_owner_link_dropped == 1L & s13_control == 0L] && A[ijv_id == "SYN00006", s13_control == 1L])
  ok("S13 coding", "controls are IJVs 4, 6 and 10 (EU-hosted, no UK-set link)", setequal(A[s13_control == 1L, ijv_id], sprintf("SYN%05d", c(4, 6, 10))))
  ok("S13 coding", "third-country pair (IJV 7) in neither group", A[ijv_id == "SYN00007", s13_third_country == 1L & s13_sample == 0L])
  ok("S13 coding", "gb_ie only for IJV 3", setequal(A[gb_ie == 1L, ijv_id], "SYN00003"))
  ok("S13 coding", "Rule C: IJV 1 (DE 60) control-linked; IJV 12 (FR 50) and IJV 3 (IE 40) not",
     A[ijv_id == "SYN00001", control_linked] == 1L && A[ijv_id %chin% c("SYN00012", "SYN00003"), all(control_linked == 0L)] &&
       A[ijv_id == "SYN00012", eu_stake_band] == "exactly_50" && A[ijv_id == "SYN00003", eu_stake_band] == "below_50")
  ok("S13 coding", "dyads: exposure pair, foreign direct parent, foreign ultimate owner",
     A[ijv_id == "SYN00001", dyad] == "GB-DE" && A[ijv_id == "SYN00004", dyad] == "FR-US" && A[ijv_id == "SYN00006", dyad] == "IT-JP")
  ok("Listed JVs", "Orbis 'Listed' (IJV 1) and Capital IQ with ISIN (IJV 11) flagged; 'Delisted' (IJV 12) not",
     setequal(A[flag_listed == 1L, ijv_id], c("SYN00001", "SYN00011")))
  ok("Namibia", "host country code NA kept as a value", A[ijv_id == "SYN00009", host_country] == "NA")
  # Panels: identities, sums, keys.
  for (g in names(P)) {
    d <- P[[g]]; key <- names(d)[2]
    ok("identities", sprintf("%s: A3 identities hold on every row", g), isTRUE(tryCatch(check_identities(d), error = function(e) FALSE)))
    hk <- c(domain = "domain", domain_b = "domain_b", level = "level", level_b = "level_b", seniority = "seniority", fn = "fn", role50 = "role50")[[g]]
    ok("sums", sprintf("%s: cell hires sum to the hires with a value of the grain", g), sum(d$n_hires) == H[!is.na(get(hk)), .N])
    ok("keys", sprintf("%s: one row per IJV x %s x year", g, key), !anyDuplicated(d, by = c("ijv_id", key, "year")))
  }
  ok("grains", "REG in the domain panel, REG_B in the domain-b panel", "REG" %chin% P$domain$domain && "REG_B" %chin% P$domain_b$domain &&
       !"REG_B" %chin% P$domain$domain && !"REG" %chin% P$domain_b$domain)
  ok("grains", "regressors complete in the domain panels", !anyNA(P$domain$coord_dependence) && !anyNA(P$domain_b$local_embeddedness))
  ok("grains", "resource dependence set for some cells", any(!is.na(P$domain$rd_core)))
  LG3 <- readLines(file.path(B, "sample-construction-log.md"))
  ok("grains", "parents with a code reach an OEWS industry, short codes through the 3-digit match (20 of 24)",
     any(grepl("parents with an OEWS industry", LG3, fixed = TRUE) & grepl("| 20 | parents", LG3, fixed = TRUE)))
  ok("grains", "rater scores on the role_k50 panel", any(!is.na(P$role50$coord_dependence_rater)))
  have <- data.table(column = names(P$domain), class = vapply(P$domain, function(x) class(x)[1], ""))
  compare_schema(have, "synthetic domain panel", expected_schema(), FORMULA_VARS$domain)
  hl <- data.table(column = names(P$level), class = vapply(P$level, function(x) class(x)[1], ""))
  mv <- setdiff(FORMULA_VARS$level, hl$column)
  ok("schema", "synthetic level panel: every variable of the C1 and level models is present", !length(mv), paste(mv, collapse = ", "))

  # ---- Robustness sample u10: core_main plus the extra IJVs 13 to 15 ----
  cu <- panel_config("synthetic", "u10")
  rdu <- function(n) as.data.table(arrow::read_parquet(file.path(B, sprintf("panel-%s-%s.parquet", n, cu$tag))))
  HU <- rdu("hires"); AU <- rdu("ijv-attributes"); IYU <- rdu("ijv-year"); IY0 <- rd("ijv-year")
  PU <- list(domain = rdu("ijv-domain-year"), domain_b = rdu("ijv-domain-b-year"), level = rdu("ijv-level-year"), level_b = rdu("ijv-level-b-year"),
             seniority = rdu("ijv-seniority-year"), fn = rdu("ijv-function-year"), role50 = rdu("ijv-role50-year"))
  LGU <- fread(file.path(B, sprintf("panel-build-log-%s.csv", cu$tag)), colClasses = "character")
  main_ids <- A$ijv_id; extra_ids <- setdiff(AU$ijv_id, main_ids)
  ok("sample u10", "IJV set is core_main plus the three extra IJVs", setequal(AU$ijv_id, c(main_ids, sprintf("SYN%05d", 13:15))))
  EU <- fread(file.path("data/synthetic/panel-build-synthetic-2026-11-26", "seeded-cases-u10_extra.csv"), colClasses = "character")
  for (i in seq_len(nrow(EU))) {
    e <- EU[i]; h <- HU[user_id == as.numeric(e$user_id) & jv_bvdid == e$jv_bvdid]
    got <- if (e$what == "n_hires_person") as.character(nrow(h)) else if (nrow(h) == 1L) as.character(h[[e$what]]) else sprintf("%d hire rows", nrow(h))
    want <- if (e$value == "") NA_character_ else e$value
    ok(e$case, sprintf("%s = %s (sample u10)", e$what, ifelse(is.na(want), "NA", want)), identical(got, want), sprintf("got %s", ifelse(is.na(got), "NA", got)))
  }
  same_rows <- function(x, y, key) {
    x <- copy(x)[, intersect(names(y), names(x)), with = FALSE]; y <- copy(y)[, names(x), with = FALSE]
    setorderv(x, key); setorderv(y, key)
    isTRUE(all.equal(x, y, check.attributes = FALSE))
  }
  ok("sample u10", "core_main hires equal the main build", same_rows(HU[jv_bvdid %chin% main_ids], H, c("jv_bvdid", "user_id")) && setequal(names(HU), names(H)))
  ok("sample u10", "core_main attributes equal the main build (new columns aside)",
     same_rows(AU[ijv_id %chin% main_ids], A, "ijv_id") && setequal(setdiff(names(AU), names(A)), c("sample_part", "ciq_in_pull", "flag_listed_ciq", "flag_listed_ciq_public", "flag_listed_any")))
  ok("sample u10", "core_main IJV-year rows equal the main build", same_rows(IYU[ijv_id %chin% main_ids], IY0, c("ijv_id", "year")))
  for (g in names(PU)) {
    key <- names(P[[g]])[2]
    ok("sample u10", sprintf("%s panel: core_main rows equal the main build; only sample_part added", g),
       same_rows(PU[[g]][ijv_id %chin% main_ids], P[[g]], c("ijv_id", key, "year")) && identical(setdiff(names(PU[[g]]), names(P[[g]])), "sample_part"))
    hk <- c(domain = "domain", domain_b = "domain_b", level = "level", level_b = "level_b", seniority = "seniority", fn = "fn", role50 = "role50")[[g]]
    ok("sample u10", sprintf("%s panel: identities, hire sums, unique keys, sample_part set", g),
       isTRUE(tryCatch(check_identities(PU[[g]]), error = function(e) FALSE)) && sum(PU[[g]]$n_hires) == HU[!is.na(get(hk)), .N] &&
         !anyDuplicated(PU[[g]], by = c("ijv_id", key, "year")) && !anyNA(PU[[g]]$sample_part) && any(PU[[g]]$ijv_id %chin% extra_ids))
  }
  ok("sample u10", "history copies across the two folders removed once (log: main count plus the 2 seeded copies of X03)",
     as.numeric(LGU[part == "4 Histories" & grepl("repeated", step), removed]) == as.numeric(LG[part == "4 Histories" & grepl("repeated", step), removed]) + 2)
  ok("sample u10", "log: hired people of the extra IJVs with history in main only / sample only / both / neither = 1 / 21 / 1 / 0",
     LGU[grepl("history in the main extract only", step, fixed = TRUE), n] == "1 / 21 / 1 / 0")
  ok("sample u10", "log: hired people of the extra IJVs with education in main only / sample only / both / none = 1 / 1 / 0 / 21",
     LGU[grepl("education records in the main extract only", step, fixed = TRUE), n] == "1 / 1 / 0 / 21")
  ok("sample u10", "extra IJVs: S13 coded from the sample's exposure file (IJV 13 exposed GB-DE, stake exactly 50, not control-linked; 14 and 15 controls); core_main coding unchanged",
     AU[ijv_id == "SYN00013", exposed == 1L & pair_exposure == "GB-DE" & s13_sample == 1L & eu_stake_band == "exactly_50" & control_linked == 0L &
          linked == 1L & dyad == "GB-DE" & dyad_source == "exposure_pair" & sample_part == "u10_extra"] &&
       AU[ijv_id %chin% c("SYN00014", "SYN00015"), all(exposed == 0L & s13_control == 1L & s13_sample == 1L)] &&
       AU[ijv_id == "SYN00015", is.na(exposed_guo)] && AU[ijv_id == "SYN00001", exposed == 1L & sample_part == "core_main"])
  ok("sample u10", "extra IJVs: shock and event_time set on the panel rows (event_time = year - 2021 for the exposed IJV 13)",
     PU$level[ijv_id == "SYN00013", all(event_time == year - 2021L & shock == as.integer(year >= 2021L))] &&
       PU$level[ijv_id %chin% c("SYN00014", "SYN00015"), all(is.na(event_time) & shock == 0L)])
  ok("sample u10", "extra IJVs: coverage_ratio missing (no Orbis headcounts)", IYU[ijv_id %chin% extra_ids, all(is.na(coverage_ratio))] && IYU[ijv_id %chin% extra_ids, .N] > 0L)
  ok("sample u10", "extra IJVs: resource dependence missing (parents outside the parent-industry table)",
     PU$domain[ijv_id %chin% extra_ids, all(is.na(rd_core) & is.na(rd_ratio) & rd_code_missing == 1L & is.na(rd_any_coded))])
  ok("sample u10", "listing: IJV 11 (Public Company, equity delisted, units active) not listed under the proposed rule, listed under the alternative",
     AU[ijv_id == "SYN00011", ciq_in_pull == 1L & flag_listed_ciq == 0L & flag_listed_ciq_public == 1L & flag_listed_any == 0L & flag_listed == 1L])
  ok("sample u10", "listing: Capital IQ-sourced extra IJV 15 outside the pull has missing Capital IQ flags; Orbis IJVs follow flag_listed",
     AU[ijv_id == "SYN00015", ciq_in_pull == 0L & is.na(flag_listed_ciq) & is.na(flag_listed_any) & flag_listed == 1L] &&
       AU[source == "orbis", all(is.na(flag_listed_ciq) & flag_listed_any == flag_listed)])
  LT <- as.data.table(arrow::read_parquet(cfg$listing))
  ok("listing table", "03b writes one row per core_main IJV with the proposed and alternative flags",
     setequal(LT$ijv_id, main_ids) && LT[ijv_id == "SYN00011", flag_listed_ciq == 0L & flag_listed_ciq_public == 1L] &&
       LT[source == "orbis", all(is.na(flag_listed_ciq) & flag_listed_any == flag_listed)])
  # ciq_listing() on a constructed table: equity with an active item; equity delisted (Public Company); units
  # only; no security; outside the pull; Orbis-sourced.
  ta <- data.table(ijv_id = c("CIQ1", "CIQ2", "CIQ3", "CIQ4", "CIQ5", "ORB1"), source = c(rep("ciq", 5), "orbis"))
  rf <- readRDS(cfg$ciq_ref)
  tl <- ciq_listing(ta, data.table(companyid = 1:4, companytypeid = c(5L, 4L, 5L, 5L)),
                    data.table(securityid = c(11, 21, 31), companyid = c(1, 2, 3), securitysubtypeid = c(1L, 1L, 2L)),
                    data.table(securityid = c(11, 21, 31), tradingitemstatusid = c(15L, 4L, 15L)), rf)
  ok("listing rule", "constructed cases: listed only with an equity security that has an active trading item; NA outside the pull and for Orbis",
     identical(tl$flag_listed_ciq, c(1L, 0L, 0L, 0L, NA, NA)) && identical(tl$flag_listed_ciq_public, c(0L, 1L, 0L, 0L, NA, NA)) &&
       identical(tl$ciq_in_pull, c(1L, 1L, 1L, 1L, 0L, NA)))
  hu <- data.table(column = names(PU$domain), class = vapply(PU$domain, function(x) class(x)[1], ""))
  compare_schema(hu, "synthetic u10 domain panel", expected_schema(), FORMULA_VARS$domain)
  out <- "data/synthetic/panel-build-test-synthetic-2026-11-26.md"
} else {
  cr <- panel_config("real", SAMPLE)
  f <- function(n) file.path(paths$processed, sprintf("panel-%s-%s.parquet", n, cr$tag))
  compare_schema(schema_of(f("ijv-domain-year")), "real domain panel", expected_schema(), FORMULA_VARS$domain)
  compare_schema(schema_of(f("ijv-domain-b-year")), "real domain-b panel", expected_schema(), FORMULA_VARS$domain)
  hl <- schema_of(f("ijv-level-year"))
  mv <- setdiff(FORMULA_VARS$level, hl$column)
  ok("schema", "real level panel: every variable of the C1 and level models is present", !length(mv), paste(mv, collapse = ", "))
  if (!is.null(SAMPLE)) {
    # Robustness sample: same columns as the v2 main panels plus sample_part; listing columns in the attributes.
    c0 <- panel_config("real")
    f0 <- function(n) file.path(paths$processed, sprintf("panel-%s-%s.parquet", n, c0$tag))
    for (n in c("ijv-domain-year", "ijv-domain-b-year", "ijv-level-year", "ijv-level-b-year", "ijv-seniority-year", "ijv-function-year", "ijv-role50-year")) {
      s1 <- schema_of(f(n)); s0 <- schema_of(f0(n))
      m <- merge(s0, s1, by = "column", suffixes = c("_v2", "_sample"))
      ok("schema sample", sprintf("%s: columns and types of the v2 main panel, plus sample_part", n),
         setequal(setdiff(s1$column, s0$column), "sample_part") && !length(setdiff(s0$column, s1$column)) && m[, all(class_v2 == class_sample)])
    }
    sa <- schema_of(f("ijv-attributes"))
    ok("schema sample", "attributes: sample_part and the Capital IQ listing columns present",
       all(c("sample_part", "ciq_in_pull", "flag_listed_ciq", "flag_listed_ciq_public", "flag_listed_any", "flag_listed") %chin% sa$column))
  }
  out <- file.path(paths$interim, sprintf("panel-schema-check-%s-%s.md", cr$tag, cr$run))
}
RS <- rbindlist(res)
writeLines(c(sprintf("# Panel build check (%s), %s", MODE, format(Sys.Date())), "",
  "Written by `code/R/tests/check_panel_build.R`.", if (MODE == "real") "Only the parquet schemas of the real panels were read (column names and types); no row, no estimate." else
  "Simulated data only (`code/R/tests/synthetic_panel_build.R`, seed 20261126).", "",
  sprintf("Result: %d of %d checks pass.", RS[result == "PASS", .N], nrow(RS)), "",
  knitr::kable(RS, format = "pipe")), out)
message(sprintf("%d of %d checks pass; report %s", RS[result == "PASS", .N], nrow(RS), out))
