# Shared by 3c, 3d and 3e: county jobs by industry and residents aged 15-64.
# Returns tables only; downloads are cached in canada_exposure_2026/raw.

jobs_dir <- here::here("Data/county/canada_exposure_2026/raw")
fetch_to <- function(url, name, dir = jobs_dir) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dir, name)
  if (!file.exists(f)) download.file(url, f, mode = "wb", quiet = TRUE)
  f
}

# County Business Patterns 2023, NAICS 3-digit
county_jobs <- function() {
  cbp_url <- "https://www2.census.gov/programs-surveys/cbp/datasets/2023/%s.zip"
  read_cbp <- function(name) fread(cmd = sprintf("unzip -p '%s' %s.txt",
    fetch_to(sprintf(cbp_url, name), paste0(name, ".zip")), name), colClasses = "character")
  co <- read_cbp("cbp23co")[, .(st = fipstate, fips = paste0(fipstate, fipscty), naics, emp = as.numeric(emp))]
  co <- co[substr(fips, 3, 5) != "999" | grepl("^3\\d\\d///$", naics)]   # keep statewide mfg rows for sums
  sf <- read_cbp("cbp23st")[lfo == "-", .(st = fipstate, naics, emp = as.numeric(emp))]
  real <- function(f) substr(f, 3, 5) != "999"

  # Fill missing industry detail in manufacturing (CBP gives some counties only the sector total)
  pub <- co[grepl("^3\\d\\d///$", naics), .(st, fips, naics3 = substr(naics, 1, 3), emp)]
  gap <- co[naics == "31----" & real(fips), .(st, fips, total = emp)]
  gap[pub[, .(det = sum(emp)), by = fips], on = "fips", det := i.det][, gap := pmax(total - fcoalesce(det, 0), 0)]
  res <- sf[grepl("^3\\d\\d///$", naics), .(st, naics3 = substr(naics, 1, 3), state_emp = emp)]
  res[pub[, .(cty = sum(emp)), by = .(st, naics3)], on = .(st, naics3), cty := i.cty][, resid := pmax(state_emp - fcoalesce(cty, 0), 0)]
  imp <- gap[gap > 0][res, on = "st", allow.cartesian = TRUE, nomatch = 0][!pub, on = .(fips, naics3)]
  imp[, w := if (sum(resid) > 0) resid / sum(resid) else state_emp / sum(state_emp), by = fips]

  jobs <- rbind(co[grepl("^\\d{3}///$", naics) & real(fips), .(fips, naics3 = substr(naics, 1, 3), emp, filled = FALSE)],
                imp[, .(fips, naics3, emp = gap * w, filled = TRUE)])
  jobs[, share := emp / sum(emp), by = naics3]                    # county share of US jobs
  list(jobs = jobs, gap = gap, imp = imp)
}

# Residents aged 15-64, July 2023 (Census estimates)
county_pop <- function() {
  pop <- fread(fetch_to(
    "https://www2.census.gov/programs-surveys/popest/datasets/2020-2025/counties/asrh/cc-est2025-agesex-all.csv",
    "cc-est2025-agesex-all.csv"), encoding = "Latin-1",
    select = c("STATE", "COUNTY", "STNAME", "CTYNAME", "YEAR", "AGE1544_TOT", "AGE4564_TOT"))[YEAR == 5]
  pop[, .(fips = sprintf("%02d%03d", STATE, COUNTY), state = STNAME, county = CTYNAME,
          pop1564 = AGE1544_TOT + AGE4564_TOT)]
}

# Farm jobs, owners included (BEA; County Business Patterns leaves farms out)
county_farm_jobs <- function(pop, year = "2022") {
  z <- fetch_to("https://apps.bea.gov/regional/zip/CAEMP25N.zip", "CAEMP25N.zip")
  bea <- fread(cmd = sprintf("unzip -p '%s' 'CAEMP25N__ALL_AREAS_2001_2022.csv'", z), fill = TRUE, colClasses = "character")
  d <- bea[LineCode == "70", .(fips = trimws(gsub('"', "", GeoFIPS)), name = GeoName,
                               emp = suppressWarnings(as.numeric(get(year))))]
  # BEA merges some Virginia cities (and Kalawao, HI) into a neighbour: use the named county
  va <- pop[state == "Virginia" & grepl(" County$", county)]
  d[substr(fips, 1, 3) == "519", fips := va$fips[match(sub("( \\+|,).*", "", name), sub(" County$", "", va$county))]]
  d[fips == "15901", fips := "15009"]
  d[fips %in% pop$fips & !is.na(emp), .(emp = sum(emp)), by = fips]
}
