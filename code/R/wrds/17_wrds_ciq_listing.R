# 17_wrds_ciq_listing.R
# WRDS pull of the listing status of the Capital IQ-sourced IJVs (jv_bvdid
# starting with "CIQ"; 1,428 of the 7,460 IJVs in core_main), which carry no
# listing status in the frame. Robustness 13d of the pre-analysis plan (drop
# listed IJVs); PI in chat on 2026-12-01: "Seek Capital IQ status"
# (docs/decisions.md). Columns checked against data/interim/wrds-catalog-ciq-2026-12-01.csv.
#   company    ciq_common.ciqcompany: companyid, companytypeid, companystatustypeid
#              (no name, address or other text)
#   securities ciq_common.ciqsecurity: securityid, companyid, securitysubtypeid,
#              securitystartdate, securityenddate, primaryflag (no security name)
#   trading    ciq_common.ciqtradingitem for those securities: tradingitemid,
#              securityid, exchangeid, tradingitemstatusid, primaryflag (no ticker)
#   reference  ciqcompanytype, ciqcompanystatustype, ciqsecuritysubtype,
#              ciqsecuritytype, ciqsecuritygroup, ciqtradingitemstatus, ciqexchange
#              (exchangeid, exchangename, countryid), small, pulled whole
# The listed flag itself is derived in the panel build from these tables
# (rule to be stated there); this script only pulls and logs pooled counts.
#
# Credentials: WRDS_USERNAME and WRDS_PASSWORD in ~/.Renviron.
# Run: "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/wrds/17_wrds_ciq_listing.R
# Outputs (gitignored, licensed data):
#   data/raw/ciq-jv-company-2026-12-01.parquet
#   data/raw/ciq-jv-securities-2026-12-01.parquet
#   data/raw/ciq-jv-tradingitems-2026-12-01.parquet
#   data/raw/ciq-listing-reference-2026-12-01.rds (named list of the reference tables)
#   data/interim/wrds-ciq-listing-log-2026-12-01.md

source("code/R/00_setup.R")
require_pkgs(c("arrow", "DBI", "RPostgres"))
RUN <- "v3-2026-10-09"
PULL_DATE <- "2026-12-01"
CHUNK <- 2000L
f_ijv  <- file.path(paths$processed, sprintf("ijv-matched-%s.csv", RUN))
f_co   <- file.path(paths$raw, sprintf("ciq-jv-company-%s.parquet", PULL_DATE))
f_sec  <- file.path(paths$raw, sprintf("ciq-jv-securities-%s.parquet", PULL_DATE))
f_ti   <- file.path(paths$raw, sprintf("ciq-jv-tradingitems-%s.parquet", PULL_DATE))
f_ref  <- file.path(paths$raw, sprintf("ciq-listing-reference-%s.rds", PULL_DATE))
f_log  <- file.path(paths$interim, sprintf("wrds-ciq-listing-log-%s.md", PULL_DATE))
log_line <- function(...) {
  msg <- sprintf(...)
  message(format(Sys.time(), "%H:%M:%S"), " ", msg)
  cat("- ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), " ", msg, "\n", file = f_log, append = TRUE, sep = "")
}

ijv <- fread(f_ijv, colClasses = list(character = "jv_bvdid"), na.strings = "", select = "jv_bvdid")
ids <- sort(unique(as.numeric(sub("^CIQ", "", ijv$jv_bvdid[startsWith(ijv$jv_bvdid, "CIQ")]))))
stopifnot(!anyNA(ids))
log_line("Capital IQ-sourced IJVs in core_main: %d company ids", length(ids))

con <- DBI::dbConnect(RPostgres::Postgres(), host = "wrds-pgdata.wharton.upenn.edu", port = 9737,
                      dbname = "wrds", sslmode = "require",
                      user = Sys.getenv("WRDS_USERNAME"), password = Sys.getenv("WRDS_PASSWORD"))
on.exit(DBI::dbDisconnect(con), add = TRUE)
q <- function(sql) as.data.table(DBI::dbGetQuery(con, sql))
by_ids <- function(tmpl, v) rbindlist(lapply(split(v, ceiling(seq_along(v) / CHUNK)), function(b)
  q(sprintf(tmpl, paste(sprintf("%.0f", b), collapse = ",")))), fill = TRUE)

if (!file.exists(f_co)) {
  d <- by_ids("SELECT companyid, companytypeid, companystatustypeid FROM ciq_common.ciqcompany WHERE companyid IN (%s)", ids)
  arrow::write_parquet(d, f_co)
  log_line("company: %d rows for %d of %d ids", nrow(d), uniqueN(d$companyid), length(ids))
}
if (!file.exists(f_sec)) {
  d <- by_ids("SELECT securityid, companyid, securitysubtypeid, securitystartdate, securityenddate, primaryflag
               FROM ciq_common.ciqsecurity WHERE companyid IN (%s)", ids)
  arrow::write_parquet(d, f_sec)
  log_line("securities: %d rows for %d companies", nrow(d), uniqueN(d$companyid))
}
if (!file.exists(f_ti)) {
  sec <- as.data.table(arrow::read_parquet(f_sec))
  sids <- sort(unique(as.numeric(sec$securityid)))
  d <- if (length(sids)) by_ids("SELECT tradingitemid, securityid, exchangeid, tradingitemstatusid, primaryflag
                                 FROM ciq_common.ciqtradingitem WHERE securityid IN (%s)", sids) else data.table()
  arrow::write_parquet(d, f_ti)
  log_line("trading items: %d rows for %d securities", nrow(d), if (nrow(d)) uniqueN(d$securityid) else 0L)
}
if (!file.exists(f_ref)) {
  ref <- list(
    companytype   = q("SELECT companytypeid, companytypename FROM ciq_common.ciqcompanytype"),
    companystatus = q("SELECT companystatustypeid, companystatustypename FROM ciq_common.ciqcompanystatustype"),
    secsubtype    = q("SELECT securitysubtypeid, securitysubtypename, securitytypeid FROM ciq_common.ciqsecuritysubtype"),
    sectype       = q("SELECT securitytypeid, securitytypename, securitygroupid FROM ciq_common.ciqsecuritytype"),
    secgroup      = q("SELECT securitygroupid, securitygroupname FROM ciq_common.ciqsecuritygroup"),
    tistatus      = q("SELECT tradingitemstatusid, tradingitemstatusname FROM ciq_common.ciqtradingitemstatus"),
    exchange      = q("SELECT exchangeid, exchangename, countryid FROM ciq_common.ciqexchange"))
  saveRDS(ref, f_ref)
  log_line("reference tables: %s", paste(sprintf("%s %d", names(ref), vapply(ref, nrow, 1L)), collapse = ", "))
}

# Pooled counts for the log (no row of licensed data).
co <- as.data.table(arrow::read_parquet(f_co)); ref <- readRDS(f_ref)
co <- merge(co, ref$companytype, by = "companytypeid", all.x = TRUE)
co <- merge(co, ref$companystatus, by = "companystatustypeid", all.x = TRUE)
log_line("company type (IJVs): %s", co[, .N, by = companytypename][order(-N), paste(sprintf("%s %d", companytypename, N), collapse = "; ")])
log_line("company status (IJVs): %s", co[, .N, by = companystatustypename][order(-N), paste(sprintf("%s %d", companystatustypename, N), collapse = "; ")])
sec <- as.data.table(arrow::read_parquet(f_sec)); ti <- as.data.table(arrow::read_parquet(f_ti))
if (nrow(sec)) {
  sec <- merge(sec, ref$secsubtype, by = "securitysubtypeid", all.x = TRUE)
  sec <- merge(sec, ref$sectype, by = "securitytypeid", all.x = TRUE)
  sec <- merge(sec, ref$secgroup, by = "securitygroupid", all.x = TRUE)
  log_line("securities by group: %s", sec[, .N, by = securitygroupname][order(-N), paste(sprintf("%s %d", securitygroupname, N), collapse = "; ")])
}
if (nrow(ti)) {
  ti <- merge(ti, ref$tistatus, by = "tradingitemstatusid", all.x = TRUE)
  log_line("trading items by status: %s", ti[, .N, by = tradingitemstatusname][order(-N), paste(sprintf("%s %d", tradingitemstatusname, N), collapse = "; ")])
  eq <- merge(ti, sec[, .(securityid, companyid, securitygroupname)], by = "securityid")
  log_line("IJVs with an equity security that has an active trading item: %d",
           eq[securitygroupname %chin% "Equity" & tradingitemstatusname %chin% "Active", uniqueN(companyid)])
}
log_line("done")
