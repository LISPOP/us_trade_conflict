# County exposure to US tariffs on Canadian goods, 2025-2026.
# Same method as 3c (Blanchard, Bown & Chor): tariff $ by product -> industry -> county jobs.
# Units: US$ of new tariff per resident aged 15-64. Notes: README in the output folder.

suppressMessages({ library(data.table); library(here) })
here::i_am("R_Scripts/3d_build_us_tariff_exposure_2026.R")
options(timeout = 1800)
source(here("R_Scripts/county_jobs.R"))
us_dir <- here("Data/county/us_tariff_exposure_2026")
us_raw <- file.path(us_dir, "raw")                 # downloads; not in git

# 1. Product lists (US customs, saved as text in lists/) --------------
list_txt <- function(f) readLines(file.path(us_dir, "lists", f), warn = FALSE)
codes <- function(l) {                             # HTS codes of 4-10 digits, dots removed
  x <- unlist(regmatches(l, gregexpr("\\b\\d{4}(\\.\\d{2}(\\.\\d{2}(\\d{2})?)?)?\\b", l, perl = TRUE)))
  x <- unique(gsub("\\.", "", x)); x[substr(x, 1, 2) >= "01" & substr(x, 1, 2) <= "97"]
}
codes6 <- function(l) { x <- codes(l); x[nchar(x) >= 6] }   # skips page numbers and years
between <- function(l, from, to) { i <- grep(from, l)[1]; j <- grep(to, l); l[(i + 1):(j[j > i][1] - 1)] }

l <- list_txt("section338_canada_2026-10-30.txt")  # 50%, list in force on election day
s338     <- codes6(c(between(l, "^9903.03.12", "^9903.03.13"), between(l, "^9903.03.14", "^9903.03.15")))
s338_dairy <- codes6(between(l, "^9903.03.13", "^9903.03.14"))   # does not stack on Section 232

l <- list_txt("section232_metals_2026-06-08.txt")
metal50 <- codes(between(l, "^9903.82.02", "^9903.82.03"))
metal15 <- codes6(between(l, "^9903.82.10", "^9903.82.12"))
m <- between(l, "^9903.82.09", "^9903.82.10"); k <- grep("^\\(xi\\)", m)
metal25 <- codes6(m[1:(k - 1)]); machines <- codes6(m[k:length(m)])

l <- list_txt("section232_trucks_buses.txt"); k <- grep("9903\\.74", l)
trucks <- codes6(l[k[1]:(k[2] - 1)]); buses <- codes6(l[k[2]:(k[3] - 1)])
parts <- c(codes6(l[k[3]:length(l)]), codes6(list_txt("section232_auto_parts.txt")))
# Cars and light trucks: CBP message 64624801. Lumber and furniture: 66492057
cars <- c("870322", "870323", "870324", "870331", "870332", "870333", "870340", "870350", "870360",
          "870370", "870380", "870390", "870421", "870431", "870441", "870451", "870460")
lumber <- c("44031100", "44032101", "44032201", "44032301", "44032401", "44032501", "44032601", "44039901",
            "44061100", "44069100", "44071100", "44071200", "44071300", "44071400", "44071900")
furniture <- c("9401614011", "9401614031", "9401616011", "9401616031", "9403409060", "9403608093", "9403910080")

l <- list_txt("section301_forced_labor_2026-07-24.txt")     # exemptions from the 10% tariff
k <- function(p) grep(p, l)[1]
exempt301 <- codes6(c(l[(k("^9903.05.86") + 2):(k("^9903.05.87") - 1)],
                      l[(k("^9903.05.89") + 4):(k("^9903.95.90") - 1)]))

# 2. US imports from Canada by product and USMCA status (Census) -------
us_imports <- function(yymm) {                     # Canada = country 1220
  f <- file.path(us_raw, sprintf("us_imports_canada_%s.csv", yymm))
  if (!file.exists(f)) {
    z <- tempfile(fileext = ".zip")
    download.file(sprintf("https://www.census.gov/trade/downloads/20%s/Merch/im_m/IMDB%s.ZIP", substr(yymm, 1, 2), yymm),
                  z, mode = "wb", quiet = TRUE)
    n <- unzip(z, list = TRUE)$Name
    awk <- "LC_ALL=C awk 'substr($0,11,4)==\"1220\"{s=substr($0,15,2); gsub(/ /,\"\",s); print substr($0,1,10)\",\"s\",\"substr($0,74,15)+0\",\"substr($0,104,15)+0\",\"substr($0,404,15)+0\",\"substr($0,434,15)+0}'"
    d <- fread(cmd = sprintf("unzip -p '%s' '%s' | %s", z, grep("^imp_detl.txt$", n, ignore.case = TRUE, value = TRUE), awk),
               colClasses = list(character = 1:2), col.names = c("hs10", "spi", "val_mo", "duty_mo", "val_yr", "duty_yr"))
    d <- d[, lapply(.SD, function(v) sum(as.numeric(v))), by = .(hs10, usmca = spi %in% c("S", "S+")),
           .SDcols = c("val_mo", "duty_mo", "val_yr", "duty_yr")]
    dir.create(us_raw, recursive = TRUE, showWarnings = FALSE); fwrite(d, f)
    g <- file.path(us_raw, "hs10_naics.csv")       # product -> industry table, same zip
    if (yymm == "2412") {
      cc <- iconv(readLines(unz(z, "CONCORD.txt"), encoding = "latin1"), "latin1", "ASCII", sub = " ")
      fwrite(data.table(hs10 = substr(cc, 1, 10), naics = substr(cc, 227, 232)), g); closeAllConnections()
    }
    unlink(z)
  }
  fread(f, colClasses = list(character = "hs10", numeric = c("val_mo", "duty_mo", "val_yr", "duty_yr")))
}
im24 <- us_imports("2412"); im25 <- us_imports("2512"); im26 <- us_imports("2610")
naics <- fread(file.path(us_raw, "hs10_naics.csv"), colClasses = "character")

# Look up a rate by product, falling back to broader product groups
by_level <- function(d, num, den, hs, min_val = 0, split_by = NULL) {
  ans <- rep(NA_real_, length(hs)); key <- if (is.null(split_by)) TRUE else split_by
  d <- copy(d)[, u := if (is.null(split_by)) TRUE else usmca]
  for (n in c(10, 6, 4, 2)) {
    r <- d[, .(r = sum(get(num)) / sum(get(den)), den = sum(get(den))),
           by = .(h = substr(hs10, 1, n), u)][den > min_val]
    ans <- fcoalesce(ans, r[data.table(h = substr(hs, 1, n), u = key), on = c("h", "u")]$r)
  }
  fcoalesce(ans, 0)
}
ym <- function(d, col) copy(d)[, u_val := get(col) * usmca][]
p <- im24[, .(v = sum(val_yr), base = sum(duty_yr)), by = hs10]
p[, share26 := by_level(ym(im26, "val_yr"), "u_val", "val_yr", hs10)]   # USMCA share in 2026
p[, share25 := by_level(ym(im25, "val_mo"), "u_val", "val_mo", hs10)]   # ... in Dec 2025
p[naics, on = "hs10", naics := i.naics]

# 3. New US tariff rates on Canadian goods, in force on 3 Nov 2026 -----
hit <- function(h, l) { ans <- logical(length(h)); for (x in split(l, nchar(l))) ans <- ans | substr(h, 1, nchar(x[1])) %in% x; ans }
x <- rbind(copy(p)[, `:=`(usmca = TRUE,  val = v * share26)],
           copy(p)[, `:=`(usmca = FALSE, val = v * (1 - share26))])
x[, `:=`(type = "", r232 = 0)]
set_rate <- function(l, with_usmca, without, lab, ok = TRUE) {     # first match wins
  w <- x$type == "" & hit(x$hs10, l) & ok
  x[w, `:=`(type = lab, r232 = fifelse(usmca, with_usmca, without))]
}
set_rate(metal50,  .50,  .50, "metals")
set_rate(metal15,  .15,  .15, "metals")            # includes most farm machinery
set_rate(machines, .20,  .25, "metals")            # 25% on non-US content; 20% matches Oct 2026 duties
set_rate(cars,     .125, .25, "autos")             # 25% on non-US content; about half, per Oct 2026 duties
set_rate(trucks,   .125, .25, "autos")
set_rate(buses,    .10,  .10, "autos")
set_rate(parts,    0,    .25, "autos", substr(x$hs10, 1, 4) %in% c("8706", "8707", "8708", "4011"))
set_rate(metal25,  .25,  .25, "metals")
set_rate(lumber,   .10,  .10, "wood")
set_rate(furniture, .25, .25, "wood")
x[, r338 := .5 * (hit(hs10, s338) | (type == "" & hit(hs10, s338_dairy)))]   # August 2026
x[, plain := type == "" & !usmca & substr(hs10, 1, 2) < "98"]
x[, r301 := .1 * (plain & substr(hs10, 1, 2) != "88" & !hit(hs10, exempt301))]
x[, total := r232 + r338 + r301]

# Expired: fentanyl tariffs (Mar 2025 - Feb 2026) at their peak, 35% or 10% on energy and potash
x[, ended := v * fifelse(usmca, 0, 1 - share25) * plain * (substr(hs10, 1, 2) != "49") *
    fifelse(substr(hs10, 1, 2) == "27" | substr(hs10, 1, 6) == "310420", .10, .35)]
# Check: rate customs actually charged in Oct 2026, less the 2024 rate
x[, paid := pmax(by_level(im26, "duty_mo", "val_mo", hs10, 1e5, usmca) - base / v, 0)]
x <- x[v > 0]

rounds <- c("metals", "autos", "wood", "sec338", "sec301", "ended", "paid")
x[, `:=`(metals = val * r232 * (type == "metals"), autos = val * r232 * (type == "autos"),
         wood = val * r232 * (type == "wood"), sec338 = val * r338, sec301 = val * r301, paid = val * paid)]
x[, naics3 := fifelse(substr(naics, 1, 3) %in% c("111", "112"), "farm", substr(naics, 1, 3))]
by_ind <- x[, lapply(.SD, sum), by = naics3, .SDcols = rounds]

# 4. County jobs, adding farm jobs (BEA 2022; not in CBP) --------------
cj <- county_jobs(); us_pop <- county_pop()
farm <- county_farm_jobs(us_pop)
us_jobs <- rbind(cj$jobs[, .(fips, naics3, emp, filled, share)],
                 farm[, .(fips, naics3 = "farm", emp, filled = FALSE, share = emp / sum(emp))])

# 5. County exposure --------------------------------------------------
spread <- function(j) j[by_ind, on = "naics3", nomatch = 0, allow.cartesian = TRUE][
  , lapply(.SD, function(v) sum(v * share)), by = fips, .SDcols = rounds]
us_out <- merge(us_pop, spread(us_jobs), by = "fips", all.x = TRUE)
us_out <- merge(us_out, spread(us_jobs[filled == TRUE])[, .(fips, f = metals + autos + wood + sec338 + sec301)], by = "fips", all.x = TRUE)
us_out <- merge(us_out, farm[, .(fips, farm_jobs = emp)], by = "fips", all.x = TRUE)
for (v in c(rounds, "f", "farm_jobs")) set(us_out, which(is.na(us_out[[v]])), v, 0)
us_out[, all := metals + autos + wood + sec338 + sec301]
equip <- x[substr(naics, 1, 6) == "333111", sum(val * total)]      # tariff $ on farm machinery
us_out[, `:=`(filled_share = fifelse(all > 0, f / all, 0), farm_jobs_per100 = 100 * farm_jobs / pop1564,
              farm_equip_cost = equip * farm_jobs / sum(farm_jobs) / pop1564)]
us_out[, c("ts_us", paste0("ts_us_", rounds)) := lapply(.SD, `/`, pop1564), .SDcols = c("all", rounds)]

# 6. Checks -----------------------------------------------------------
pct <- function(a, b) sprintf("%.1f%%", 100 * a / b)
cat(sprintf("US imports from Canada 2024: $%.0fbn. New tariff $bn: %s; total %.1f | ended %.1f | at rates paid %.1f\n",
  p[, sum(v)] / 1e9, by_ind[, paste(sprintf("%s %.1f", rounds[1:5], colSums(.SD) / 1e9), collapse = ", "), .SDcols = rounds[1:5]],
  us_out[, sum(all)] / 1e9, by_ind[, sum(ended)] / 1e9, by_ind[, sum(paid)] / 1e9))
tot <- x[, .(t = sum(val * total)), by = naics3][order(-t)]
cat("Industries (NAICS, % of tariff $):", tot[1:12, paste(naics3, round(100 * t / tot[, sum(t)], 1), collapse = ", ")],
    "| farm:", pct(tot[naics3 == "farm", t], tot[, sum(t)]), "\n")
cat("Tariff $ not reaching counties:", pct(tot[, sum(t)] - us_out[, sum(all)], tot[, sum(t)]), "\n")
fm <- x[substr(naics, 1, 6) == "333111"]
cat(sprintf("Farm machinery: 2024 imports $%.2fbn, facing a Section 232 metals tariff: %s; tariff $%.0fm (avg %.1f%%)\n",
  fm[, sum(val)] / 1e9, pct(fm[type == "metals", sum(val)], fm[, sum(val)]), equip / 1e6, 100 * equip / fm[, sum(val)]))
cat(sprintf("Counties: %d, zero exposure: %d | filled-in jobs: %s of tariff $ | farm jobs: %.2fm\n",
  nrow(us_out), us_out[ts_us == 0, .N], pct(us_out[, sum(f)], us_out[, sum(all)]), us_out[, sum(farm_jobs)] / 1e6))
ca <- fread(here("Data/county/canada_exposure_2026/county_exposure_2026.csv"), colClasses = c(fips = "character"))
both <- merge(us_out, ca[, .(fips, ts_sept26)], by = "fips")
cat(sprintf("Correlations: with rates-paid version %.3f | with ended tariffs %.2f | with Canada's retaliation (3c) %.2f, rank %.2f\n",
  both[, cor(ts_us, ts_us_paid)], both[, cor(ts_us, ts_us_ended)], both[, cor(ts_us, ts_sept26)], both[, cor(ts_us, ts_sept26, method = "spearman")]))
cat("Top states, $ per resident 15-64:", us_out[, .(r = sum(all) / sum(pop1564)), by = state][order(-r)][1:6, paste(sprintf("%s %.0f", state, r), collapse = ", ")], "\n")
cat("Top counties:", us_out[order(-ts_us)][1:5, paste(sprintf("%s, %s %.0f", county, state, ts_us), collapse = "; ")], "\n")
print(round(quantile(us_out$ts_us, c(.1, .5, .9, 1)), 1))

# 7. Write ------------------------------------------------------------
keep <- c("ts_us", paste0("ts_us_", rounds), "filled_share", "farm_jobs", "farm_jobs_per100", "farm_equip_cost")
us_out[, (keep) := lapply(.SD, round, 3), .SDcols = keep]
fwrite(us_out[, c("fips", "state", "county", "pop1564", keep), with = FALSE], file.path(us_dir, "county_us_tariff_exposure_2026.csv"))
items <- x[, .(imports_2024 = sum(val), usmca_share = first(share26), sec232 = first(type), r232 = sum(val * r232) / sum(val),
               r338 = max(r338), r301 = sum(val * r301) / sum(val)), by = .(hs10, naics)]
items <- items[r232 + r338 + r301 > 0.0005][order(hs10)]
num <- c("usmca_share", "r232", "r338", "r301"); items[, (num) := lapply(.SD, round, 3), .SDcols = num]
items[, imports_2024 := round(imports_2024)]; fwrite(items, file.path(us_dir, "us_tariff_items_2026.csv"))
