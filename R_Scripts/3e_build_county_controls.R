# County controls, mirroring section 2.5 of Blanchard, Bown & Chor (2024).
# Latest pre-election level (l_) and earlier change (d_) for each variable.
# Sources and definitions: Data/county/controls_2026/README.md

suppressMessages({ library(data.table); library(readxl); library(here) })
here::i_am("R_Scripts/3e_build_county_controls.R")
options(timeout = 1800)
source(here("R_Scripts/county_jobs.R"))
ctl_dir <- here("Data/county/controls_2026"); ctl_raw <- file.path(ctl_dir, "raw")
get_raw <- function(url, name = basename(url)) fetch_to(url, name, ctl_raw)
# Large files: keep only the needed rows
cached <- function(name, make) {
  f <- file.path(ctl_raw, name)
  if (!file.exists(f)) { dir.create(ctl_raw, recursive = TRUE, showWarnings = FALSE); fwrite(make(), f) }
  fread(f, colClasses = list(character = "fips"))
}
from_web <- function(url, ...) {
  f <- tempfile(); on.exit(unlink(f)); download.file(url, f, mode = "wb", quiet = TRUE); fread(f, ...)
}
census <- "https://www2.census.gov/programs-surveys/"

# 1. Age, sex, race: Census estimates, July 2024 and July 2020 ---------
demog <- cached("population_2020_2024.csv", function() {
  d <- from_web(paste0(census, "popest/datasets/2020-2025/counties/asrh/cc-est2025-alldata.csv"),
                encoding = "Latin-1")[YEAR %in% c(2, 6)]        # 2 = July 2020, 6 = July 2024
  d[, fips := sprintf("%02d%03d", as.integer(STATE), as.integer(COUNTY))]
  d[, .(fips, STNAME, CTYNAME, YEAR, AGEGRP, TOT_POP, TOT_FEMALE, BA_MALE, BA_FEMALE,
        NHWA_MALE, NHWA_FEMALE, H_MALE, H_FEMALE)]
})
demo <- demog[, {
  n <- TOT_POP[AGEGRP == 0]; a <- function(g) sum(TOT_POP[AGEGRP %in% g]) / n; t <- AGEGRP == 0
  .(pop = as.numeric(n), age25_34 = a(6:7), age35_44 = a(8:9), age45_54 = a(10:11), age55_64 = a(12:13), age65up = a(14:18),
    female = TOT_FEMALE[t] / n, black = (BA_MALE[t] + BA_FEMALE[t]) / n,
    white_nh = (NHWA_MALE[t] + NHWA_FEMALE[t]) / n, hispanic = (H_MALE[t] + H_FEMALE[t]) / n)
}, by = .(fips, state = STNAME, county = CTYNAME, YEAR)]

# 2. Unemployment, income, education: ACS 2020-24 and 2016-20 ----------
acs_table <- function(yr, tab) {
  path <- if (yr == 2020) "2020/prototype/5YRData/" else sprintf("%d/table-based-SF/data/5YRData/", yr)
  f <- sprintf("acsdt5y%d-%s", yr, tab)
  cached(paste0(f, ".csv"), function()
    from_web(paste0(census, "acs/summary_file/", path, f, ".dat"), sep = "|")[grepl("^0500000US", GEO_ID)][
      , fips := substr(GEO_ID, 10, 14)][])
}
acs <- function(yr) {
  e <- acs_table(yr, "b15003"); cols <- function(k) sprintf("B15003_E%03d", k)
  edu <- e[, .(fips, less_hs = rowSums(.SD[, cols(2:16), with = FALSE]) / B15003_E001,
               some_college = rowSums(.SD[, cols(19:25), with = FALSE]) / B15003_E001)]
  un <- acs_table(yr, "b23025")[, .(fips, unemployment = B23025_E005 / B23025_E003)]
  inc <- merge(acs_table(yr, "b19025"), acs_table(yr, "b11001"), by = "fips")[
    , .(fips, log_income = ifelse(B19025_E001 > 0, log(B19025_E001 / B11001_E001), NA))]   # mean household income
  Reduce(function(a, b) merge(a, b, by = "fips", all = TRUE), list(edu, un, inc))
}

# 3. Jobs by sector: County Business Patterns plus farm jobs (BEA) -----
pop_names <- county_pop()
sectors <- function(yr, farm_yr) {
  n <- sprintf("cbp%02dco", yr - 2000)
  z <- if (yr == 2023) fetch_to("", "cbp23co.zip") else
    get_raw(sprintf("%scbp/datasets/%d/%s.zip", census, yr, n))
  d <- fread(cmd = sprintf("unzip -p '%s' %s.txt", z, n), colClasses = "character")
  d <- d[fipscty != "999" & naics %in% c("------", "11----", "21----", "31----"),
         .(fips = paste0(fipstate, fipscty), naics, emp = as.numeric(emp))]
  d <- dcast(d, fips ~ naics, value.var = "emp", fill = 0)
  setnames(d, c("------", "11----", "21----", "31----"), c("all", "ag", "mining", "mfg"))
  d <- merge(d, county_farm_jobs(pop_names, farm_yr)[, .(fips, farm = emp)], by = "fips", all.x = TRUE)
  d[is.na(farm), farm := 0]
  d[, .(fips, emp_ag = (ag + farm) / (all + farm), emp_mining = mining / (all + farm), emp_mfg = mfg / (all + farm))]
}

# 4. State and local taxes per tax return, $1,000 (IRS) ---------------
salt <- function(yy) {
  d <- fread(get_raw(sprintf("https://www.irs.gov/pub/irs-soi/%dincyallnoagi.csv", yy)), encoding = "Latin-1")
  d[COUNTYFIPS != 0, .(fips = sprintf("%02d%03d", STATEFIPS, COUNTYFIPS), salt = (A18425 + A18450 + A18500) / N1)]
}

# 5. Urban share, 2020 Census (level only, as in the paper) -----------
ua <- get_raw("https://www2.census.gov/geo/docs/reference/ua/2020_UA_COUNTY.xlsx")
urban <- rbindlist(lapply(c("2020_UA_COUNTY", "CT_2022"), function(s) {
  d <- as.data.table(read_excel(ua, sheet = s)); d[, .(fips = paste0(STATE, COUNTY), l_urban = as.numeric(POPPCT_URB))] }))

# 6. Combine levels and changes ---------------------------------------
join <- function(...) Reduce(function(a, b) merge(a, b, by = "fips", all.x = TRUE), list(...))
now  <- join(demo[YEAR == 6, !"YEAR"], acs(2024), sectors(2023, "2022"), salt(23))
then <- join(demo[YEAR == 2, !c("YEAR", "state", "county")], acs(2020), sectors(2019, "2019"), salt(19))
vars <- setdiff(names(then), c("fips", "pop"))
setkey(now, fips); then <- then[now$fips, on = "fips"]
ctl <- cbind(now[, .(fips, state, county, pop2024 = pop)],
             setnames(now[, ..vars], paste0("l_", vars)),
             setnames(now[, ..vars] - then[, ..vars], paste0("d_", vars)))
ctl <- merge(ctl, urban, by = "fips", all.x = TRUE)

# 7. Checks and write -------------------------------------------------
stopifnot(!anyDuplicated(ctl$fips))
cat("Counties:", nrow(ctl), "\nNational averages (population-weighted):\n")
print(round(ctl[, sapply(.SD, weighted.mean, w = pop2024, na.rm = TRUE), .SDcols = patterns("^[ld]_")], 3))
miss <- sapply(ctl, function(v) sum(is.na(v))); cat("Missing values:\n"); print(miss[miss > 0])
cat("Missing by state:\n"); print(ctl[!complete.cases(ctl), .N, by = state])
num <- grep("^[ld]_", names(ctl), value = TRUE); ctl[, (num) := lapply(.SD, round, 5), .SDcols = num]
fwrite(ctl, file.path(ctl_dir, "county_controls_2026.csv"))
