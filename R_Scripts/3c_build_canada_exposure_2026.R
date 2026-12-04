# County exposure to Canada's September 2026 counter-tariffs.
# Method of Blanchard, Bown & Chor: tariff $ by product -> industry -> county jobs.
# Units: C$ of new tariff per resident aged 15-64. Notes: Data/county_data_sources.md

suppressMessages({ library(data.table); library(xml2); library(readxl); library(here) })
here::i_am("R_Scripts/3c_build_canada_exposure_2026.R")
options(timeout = 900)

dir <- here("Data/county/canada_exposure_2026")
raw <- file.path(dir, "raw")                       # downloads; not in git
dir.create(raw, recursive = TRUE, showWarnings = FALSE)
fetch <- function(url, name) {
  f <- file.path(raw, name)
  if (!file.exists(f)) download.file(url, f, mode = "wb", quiet = TRUE)
  f
}

# 1. Tariff lists (Canada Gazette) ----------------------------------
schedules <- function(f) {
  n <- xml_find_all(read_html(f), "//h4 | //li")
  txt <- trimws(gsub(" ", " ", xml_text(n)))
  h4 <- xml_name(n) == "h4"
  d <- data.table(head = c(NA, txt[h4])[cumsum(h4) + 1], item = txt)
  d[!h4 & grepl("^\\d{4}\\.\\d{2}\\.\\d{2}$", item)][, item := gsub("\\.", "", item)][]
}
gaz <- "https://gazette.gc.ca/rp-pr/p2/2026/2026-09-23/html/sor-dors%d-eng.html"

new <- schedules(fetch(sprintf(gaz, 186), "sor-2026-186.html"))
new <- new[grepl("^Goods Subject to \\d+% Surtax$", head)]       # drops Ch. 98-99
new[, `:=`(order = "SOR/2026-186", rate = as.numeric(gsub("\\D", "", head)) / 100)]
new[, dtau := rate]                                               # no surtax before

steel <- schedules(fetch(sprintf(gaz, 187), "sor-2026-187.html"))
steel <- steel[grepl("50% Surtax", head)]
steel[, `:=`(order = "SOR/2026-187", rate = 0.5, dtau = 0.25)]   # raised from 25%

items <- rbind(new, steel)
stopifnot(!anyDuplicated(items$item))

# 2. Canada's imports from the US by product (Statistics Canada, C$) --
cimt <- function(yr) {
  f <- file.path(raw, sprintf("cimt_us_imports_%d.csv", yr))
  if (!file.exists(f)) {
    z <- tempfile(fileext = ".zip")
    download.file(sprintf("https://www150.statcan.gc.ca/n1/pub/71-607-x/2021004/zip/CIMT-CICM_Imp_%d.zip", yr),
                  z, mode = "wb", quiet = TRUE)
    d <- fread(cmd = sprintf("unzip -p '%s' 'CIMT-CICM_Imp_%d/ODPFN014_%d12N.csv'", z, yr, yr),
               select = c(2, 3, 5, 6), colClasses = "character")
    setnames(d, c("hs10", "cty", "state", "value"))
    fwrite(d[cty == "US", .(value = sum(as.numeric(value))), by = .(hs10, state)], f)
    unlink(z)
  }
  fread(f, colClasses = c(hs10 = "character"))[, item := substr(hs10, 1, 8)][]
}

# 3. Products -> industries (Census export concordance, NAICS 3-digit) --
cc <- as.data.table(read_excel(fetch(
  "https://www.census.gov/foreign-trade/reference/codes/concordance/expconcord24.xlsx",
  "expconcord24.xlsx"), col_types = "text"))
hs_naics <- unique(cc[, .(hs6 = substr(commodity, 1, 6), naics3 = substr(naics, 1, 3))])
hs_naics[, split := 1 / .N, by = hs6]                             # equal split

tariff_by_industry <- function(imp) {
  x <- items[imp, on = "item", nomatch = 0][, .(ts = sum(dtau * value)), by = .(hs6 = substr(hs10, 1, 6), order)]
  x <- hs_naics[x, on = "hs6"]
  x[, .(ts = sum(ts * fcoalesce(split, 1))), by = .(naics3, order)]
}

# 4. County jobs by industry (County Business Patterns 2023) --------
cbp_url <- "https://www2.census.gov/programs-surveys/cbp/datasets/2023/%s.zip"
read_cbp <- function(name) fread(cmd = sprintf("unzip -p '%s' %s.txt", fetch(sprintf(cbp_url, name), paste0(name, ".zip")), name),
                                 colClasses = "character")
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
jobs[, share := emp / sum(emp), by = naics3]                      # county share of US jobs

# 5. Residents aged 15-64, July 2023 (Census estimates) -------------
pop <- fread(fetch(
  "https://www2.census.gov/programs-surveys/popest/datasets/2020-2025/counties/asrh/cc-est2025-agesex-all.csv",
  "cc-est2025-agesex-all.csv"), encoding = "Latin-1",
  select = c("STATE", "COUNTY", "STNAME", "CTYNAME", "YEAR", "AGE1544_TOT", "AGE4564_TOT"))[YEAR == 5]
pop <- pop[, .(fips = sprintf("%02d%03d", STATE, COUNTY), state = STNAME, county = CTYNAME,
               pop1564 = AGE1544_TOT + AGE4564_TOT)]

# 6. County shock -------------------------------------------------
county_tariff <- function(ind, j = jobs) {
  s <- ind[j, on = "naics3", allow.cartesian = TRUE, nomatch = 0][, .(ts = sum(ts * share)), by = .(fips, order)]
  s <- dcast(s, fips ~ order, value.var = "ts", fill = 0)
  setnames(s, c("SOR/2026-186", "SOR/2026-187"), c("list", "steel"))
}
imp24 <- cimt(2024); imp25 <- cimt(2025)
ind24 <- tariff_by_industry(imp24)
c24 <- county_tariff(ind24); c25 <- county_tariff(tariff_by_industry(imp25))
f24 <- county_tariff(ind24, jobs[filled == TRUE])                 # part from filled-in jobs

out <- merge(pop, c24, by = "fips", all.x = TRUE)
out <- merge(out, c25[, .(fips, total25 = list + steel)], by = "fips", all.x = TRUE)
out <- merge(out, f24[, .(fips, filled = list + steel)], by = "fips", all.x = TRUE)
for (v in c("list", "steel", "total25", "filled")) set(out, which(is.na(out[[v]])), v, 0)
out[, `:=`(ts_list26 = list / pop1564, ts_steel26 = steel / pop1564,
           ts_sept26 = (list + steel) / pop1564, ts_sept26_w2025 = total25 / pop1564,
           filled_share = fifelse(list + steel > 0, filled / (list + steel), 0))]

# 7. Checks -------------------------------------------------------
x24 <- items[imp24, on = "item", nomatch = 0]
cat("Tariff lines:", paste(items[, .N, by = .(order, rate)][, sprintf("%s %g%%: %d", order, 100 * rate, N)], collapse = "; "), "\n")
cat(sprintf("2024 imports covered, C$bn: %s\n", paste(x24[, sprintf("%s %.1f (tariff $ %.2f)", order[1], sum(value) / 1e9,
    sum(dtau * value) / 1e9), by = order]$V1, collapse = "; ")))
lost <- ind24[is.na(naics3) | !naics3 %in% jobs$naics3, sum(ts)] / ind24[, sum(ts)]
cat(sprintf("Tariff $ not reaching counties (no industry or not in CBP): %.1f%%\n", 100 * lost))
cat("Industries hit (NAICS, % of tariff $):", ind24[, .(p = sum(ts)), by = naics3][order(-p)][, paste(naics3, round(100 * p / sum(p), 1), collapse = ", ")], "\n")
cat(sprintf("Mfg jobs without industry detail, filled: %.0fK of %.0fK in %d counties (%.0fK left unplaced)\n",
    gap[, sum(gap)] / 1e3, gap[, sum(total)] / 1e3, gap[gap > 0, .N], (gap[, sum(gap)] - imp[, sum(gap * w)]) / 1e3))
cat(sprintf("Counties: %d, with zero exposure: %d | cor(2024 vs 2025 trade weights) = %.3f\n",
    nrow(out), out[ts_sept26 == 0, .N], out[, cor(ts_sept26, ts_sept26_w2025)]))

# state check: county shocks summed vs. exports by state of origin
st <- data.table(st = c(state.abb, "DC"), state = c(state.name, "District of Columbia"))
direct <- x24[, .(direct = sum(dtau * value)), by = .(st = state)][st, on = "st", nomatch = 0]
agg <- out[, .(cty = sum(list + steel), pop = sum(pop1564)), by = state]
chk <- merge(direct, agg, by = "state")
file <- fread(here("Data/tariffedImportsByState.csv"))[, state := sub(", State", "", State)]
chk <- merge(chk, file[, .(state, tariffedPercent)], by = "state")
chk <- merge(chk, file[, .(state, tariffedValue)], by = "state")
cat(sprintf("States: cor with state-of-origin version %.2f | with state file, per resident %.2f, share (rank) %.2f\n",
    chk[, cor(cty / pop, direct / pop)], chk[, cor(cty / pop, tariffedValue / pop)],
    chk[, cor(cty / pop, tariffedPercent, method = "spearman")]))
cat(sprintf("Share of tariff $ from filled-in jobs: %.0f%% | counties where over half is: %d\n",
    100 * out[, sum(filled) / sum(list + steel)], out[filled_share > 0.5, .N]))
cat("Top states, C$ per resident 15-64:", chk[order(-cty / pop)][1:6, paste(sprintf("%s %.0f", state, cty / pop), collapse = ", ")], "\n")
cat("Top counties:", out[order(-ts_sept26)][1:5, paste(sprintf("%s, %s %.0f", county, state, ts_sept26), collapse = "; ")], "\n")

# 8. Write ---------------------------------------------------------
num <- c("ts_list26", "ts_steel26", "ts_sept26", "ts_sept26_w2025", "filled_share")
out[, (num) := lapply(.SD, round, 3), .SDcols = num]
fwrite(out[, c("fips", "state", "county", "pop1564", num), with = FALSE],
       file.path(dir, "county_exposure_2026.csv"))
fwrite(merge(items[, .(item, order, rate, dtau)], imp24[, .(imports_2024 = sum(value)), by = item],
             by = "item", all.x = TRUE)[order(order, item)],
       file.path(dir, "surtax_items_2026.csv"), na = "")
