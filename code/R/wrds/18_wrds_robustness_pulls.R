# 18_wrds_robustness_pulls.R
# WRDS pulls for two robustness samples of the pre-analysis plan (PI go-ahead in
# chat on 2026-12-01, docs/decisions.md): core (robustness 13b; sample core_extra,
# the core IJVs outside core_main) and the usability threshold of 10 employees
# (robustness 13e; sample u10_extra). Run 09_build_matched_dataset.R for the sample
# first; this script reads its spell table and pulls, for the people and positions
# in it, what the panel build needs and the main extracts do not hold:
#   histories  revelio.individual_positions joined to the role lookup: every
#              position of the people with a spell (same columns as F6 of
#              03_wrds_full_sample.R), for people not already in
#              data/raw/revelio-histories-full-2026-10-09/
#   education  revelio.individual_user_education (same columns as
#              12_wrds_headcount_education.R), for people not already in
#              data/raw/revelio-education-full-2026-11-23/
#   onet       revelio.individual_positions: position_id and onet_code for the
#              positions in the sample's spell table (as 14_wrds_onet_code.R)
# Each step writes one parquet part per fixed block of ids (people or positions,
# sorted, after removing those already in the main extracts, which do not change);
# finished parts are skipped, so an interrupted run resumes where it stopped.
# Nothing else is pulled: no names, titles of people, salaries or free text. The
# log reports pooled counts only (no breakdown by exposure, occupation or outcome).
#
# Credentials: WRDS_USERNAME and WRDS_PASSWORD in ~/.Renviron.
# Run from the repository root:
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" code/R/wrds/18_wrds_robustness_pulls.R <u10_extra|core_extra> [histories] [education] [onet]
# With no step named, all three run.
# Outputs (gitignored, licensed data), <s> the sample:
#   data/raw/revelio-histories-<s>-2026-12-01/part-NNNN.parquet
#   data/raw/revelio-education-<s>-2026-12-01/part-NNNN.parquet
#   data/raw/revelio-jv-positions-onet-<s>-2026-12-01/part-NNNN.parquet
#   data/interim/wrds-robustness-pulls-log-2026-12-01.md

source("code/R/00_setup.R")
require_pkgs(c("arrow", "DBI", "RPostgres"))
RUN_DATE <- "2026-10-09"
PULL_DATE <- "2026-12-01"
args <- commandArgs(trailingOnly = TRUE)
SAMPLE <- intersect(args, c("u10_extra", "core_extra"))
if (length(SAMPLE) != 1L) stop("name one sample: u10_extra or core_extra", call. = FALSE)
STEPS <- intersect(args, c("histories", "education", "onet")); if (!length(STEPS)) STEPS <- c("histories", "education", "onet")
CHUNK_USERS <- 5000L
CHUNK_POS <- 5000L
f_spell  <- file.path(paths$processed, sprintf("ijv-employee-spells-v3-%s-%s.parquet", SAMPLE, RUN_DATE))
d_hist0  <- file.path(paths$raw, "revelio-histories-full-2026-10-09")
d_edu0   <- file.path(paths$raw, "revelio-education-full-2026-11-23")
d_hist   <- file.path(paths$raw, sprintf("revelio-histories-%s-%s", SAMPLE, PULL_DATE))
d_edu    <- file.path(paths$raw, sprintf("revelio-education-%s-%s", SAMPLE, PULL_DATE))
d_onet   <- file.path(paths$raw, sprintf("revelio-jv-positions-onet-%s-%s", SAMPLE, PULL_DATE))
f_log    <- file.path(paths$interim, sprintf("wrds-robustness-pulls-log-%s.md", PULL_DATE))
if (!file.exists(f_log)) cat("# WRDS pull log: robustness samples core and 10-employee threshold, ", PULL_DATE, "\n\n", file = f_log, sep = "")
log_line <- function(...) {
  msg <- sprintf(...)
  message(format(Sys.time(), "%H:%M:%S"), " ", msg)
  cat("- ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), " ", SAMPLE, " ", msg, "\n", file = f_log, append = TRUE, sep = "")
}
secs <- function(t0) as.numeric(Sys.time() - t0, units = "secs")
stopifnot(file.exists(f_spell))

connect <- function() DBI::dbConnect(RPostgres::Postgres(), host = "wrds-pgdata.wharton.upenn.edu", port = 9737,
                                     dbname = "wrds", sslmode = "require",
                                     user = Sys.getenv("WRDS_USERNAME"), password = Sys.getenv("WRDS_PASSWORD"))
con <- connect()
# A query that fails (dropped connection on a long run) is retried on a fresh connection.
q <- function(sql, tries = 4L) {
  for (i in seq_len(tries)) {
    r <- tryCatch(as.data.table(DBI::dbGetQuery(con, sql)), error = function(e) e)
    if (!inherits(r, "error")) return(r)
    log_line("query failed (try %d of %d): %s", i, tries, substr(conditionMessage(r), 1, 120))
    Sys.sleep(20 * i)
    try(DBI::dbDisconnect(con), silent = TRUE)
    con <<- connect()
  }
  stop("query failed after ", tries, " tries", call. = FALSE)
}
# Ids are compared as plain numbers (arrow reads large ids as double).
ids_in <- function(d, col) {
  fs <- list.files(d, pattern = "^part-[0-9]+[.]parquet$", full.names = TRUE)
  unique(unlist(lapply(fs, function(f) as.numeric(arrow::read_parquet(f, col_select = col)[[col]]))))
}
# Pull fixed blocks of ids into numbered parts; a part on disk is always complete.
pull_blocks <- function(label, ids, chunk, d, sql, empty) {
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  blocks <- split(ids, ceiling(seq_along(ids) / chunk))
  part <- function(i) file.path(d, sprintf("part-%04d.parquet", i))
  # Block manifest: which ids each numbered part holds (count, first and last id).
  # A rerun stops if the blocks no longer match the manifest (for example after 09
  # was rerun for the sample, the chunk size changed or the main folders grew),
  # because finished parts would otherwise be skipped although they hold other ids.
  man <- data.table(block = seq_along(blocks), n = lengths(blocks),
                    first_id = sprintf("%.0f", vapply(blocks, min, 0)), last_id = sprintf("%.0f", vapply(blocks, max, 0)))
  f_man <- file.path(d, "blocks.csv")
  if (file.exists(f_man)) {
    old <- fread(f_man, colClasses = c(block = "integer", n = "integer", first_id = "character", last_id = "character"))
    if (!isTRUE(all.equal(old, man, check.attributes = FALSE)))
      stop(sprintf("%s: the blocks differ from %s; move the folder aside and pull again", label, f_man), call. = FALSE)
  } else {
    fwrite(man, f_man)
  }
  todo <- which(!file.exists(vapply(seq_along(blocks), part, character(1))))
  log_line("%s: %d ids in %d blocks, %d blocks to pull", label, length(ids), length(blocks), length(todo))
  t0 <- Sys.time(); n_rows <- 0
  for (k in seq_along(todo)) {
    i <- todo[k]
    x <- q(sprintf(sql, paste(sprintf("%.0f", blocks[[i]]), collapse = ",")))
    if (!nrow(x)) x <- empty()
    tmp <- paste0(part(i), ".tmp")
    arrow::write_parquet(x, tmp)
    # On Windows with Dropbox a locked file can make the rename fail with only a warning.
    if (!file.rename(tmp, part(i))) stop(sprintf("%s: could not rename %s (file locked?); rerun to resume", label, tmp), call. = FALSE)
    n_rows <- n_rows + nrow(x)
    if (k %% 25 == 0 || k == length(todo)) log_line("%s: block %d of %d done, %d rows, %.0fs", label, k, length(todo), n_rows, secs(t0))
  }
  n_parts <- length(list.files(d, pattern = "^part-[0-9]+[.]parquet$"))
  if (n_parts != length(blocks)) stop(sprintf("%s: %d parts on disk for %d blocks", label, n_parts, length(blocks)), call. = FALSE)
  log_line("%s: complete, %d parts in %s", label, n_parts, d)
}

sp <- as.data.table(arrow::read_parquet(f_spell, col_select = c("user_id", "position_id")))
people <- sort(unique(as.numeric(sp$user_id)))
log_line("spell table %s: %d positions, %d people", basename(f_spell), nrow(sp), length(people))

if ("histories" %in% STEPS) {
  have <- ids_in(d_hist0, "user_id")
  users <- setdiff(people, have)
  log_line("histories: %d people already in %s, %d to pull", length(people) - length(users), basename(d_hist0), length(users))
  pull_blocks("histories", users, CHUNK_USERS, d_hist,
    "SELECT p.user_id, p.position_id, p.rcid, p.ultimate_parent_rcid, p.startdate AS start_date, p.enddate AS end_date,
            p.country, p.seniority, p.role_k17000_v3, r.role_k10_v3 AS job_category
     FROM revelio.individual_positions p
     LEFT JOIN revelio.individual_role_lookup_v3 r USING (role_k17000_v3)
     WHERE p.user_id IN (%s)",
    function() data.table(user_id = numeric(), position_id = numeric(), rcid = numeric(), ultimate_parent_rcid = numeric(),
                          start_date = as.Date(character()), end_date = as.Date(character()), country = character(),
                          seniority = numeric(), role_k17000_v3 = character(), job_category = character()))
}
if ("education" %in% STEPS) {
  have <- ids_in(d_edu0, "user_id")
  users <- setdiff(people, have)
  log_line("education: %d people already in %s (with a record), %d to query", length(people) - length(users), basename(d_edu0), length(users))
  pull_blocks("education", users, CHUNK_USERS, d_edu,
    "SELECT user_id, education_number, startdate, enddate, degree, university_country
     FROM revelio.individual_user_education WHERE user_id IN (%s)",
    function() data.table(user_id = numeric(), education_number = numeric(), startdate = as.Date(character()),
                          enddate = as.Date(character()), degree = character(), university_country = character()))
}
if ("onet" %in% STEPS) {
  pos <- sort(unique(as.numeric(sp$position_id)))
  pull_blocks("onet", pos, CHUNK_POS, d_onet,
    "SELECT position_id, onet_code FROM revelio.individual_positions WHERE position_id IN (%s)",
    function() data.table(position_id = numeric(), onet_code = character()))
  po <- rbindlist(lapply(list.files(d_onet, pattern = "^part-[0-9]+[.]parquet$", full.names = TRUE), function(f) as.data.table(arrow::read_parquet(f))))
  is_occ <- function(x) !is.na(x) & grepl("^[0-9]{2}-[0-9]{4}([.][0-9]{2})?$", x)
  log_line("onet: %d of %d spell positions found (%.1f%%), %d with an occupation code (%.1f%%)",
           uniqueN(po$position_id), length(pos), 100 * uniqueN(po$position_id) / length(pos),
           sum(is_occ(po$onet_code)), 100 * sum(is_occ(po$onet_code)) / length(pos))
}
DBI::dbDisconnect(con)
log_line("done: %s", paste(STEPS, collapse = ", "))
