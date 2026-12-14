# County-level data sources: 2026 midterm vote and trade exposure

Compiled 2026-11-11. Updated 2026-12-03 with Canada's September 2026 tariff
orders, our county exposure measure and new results sources, and 2026-12-14
with US tariffs on Canadian goods and county controls. Links were checked on
those dates.

## Downloaded to `Data/county/` (2026-11-11)

| Folder | File | Notes |
|---|---|---|
| `results_2026_civicapi/` | `counties.json` (1.3 MB) | From `jcalepos146/Electoral-Path-2026`, commit `9a5d32a` of 9 Nov 2026. Unofficial counts; re-download after certification |
| `adhm_2020/` | `ADHM-PoliticalPolarization-FileArchive.zip` (3.6 MB) | Not in git; script 4 downloads it if missing. Not extracted. Holds Stata data and do-files, including `dta/president_2000_2016.dta` and `dta/house_2002_2016.dta`, plus `Readme.pdf` |
| `bbc_2019/` | `Replication_BBC_15Oct19.zip` (9.1 MB) | Not in git; script 4 downloads it if missing. Not extracted. Holds one Stata data file, `workfile_12Jun19.dta` (18 MB), and the do-files for each table |

Checks run 2026-11-11:

- `president_2000_2016.dta` is one row per county (3,107 rows, `cty_fips`),
  with Republican two-party shares for 1992-2016 (`shnr_pres*`), the China
  import exposure measure (`d_imp_usch_pd_0008`) and its instrument
  (`d_imp_otch_lag_pd_0008`).
- `workfile_12Jun19.dta` has 3,197 rows, of which 3,111 are counties with
  values. Another 84 rows have no Canada shock: 31 with a blank FIPS code,
  50 placeholders whose codes end in 999 and 3 whose codes end in 099
  (15099, 23099, 44099). Two more placeholder rows do carry a value but
  match no county. Drop rows with a missing Canada shock before use, and
  merge on FIPS so the placeholders fall away. (`fips`, 1,459
  columns). It has separate 2018 retaliatory tariff shocks by partner,
  including **Canada** (`cty_can3_TS*`), China, Mexico and the EU.
- `counties.json` Senate figures were compared with official state feeds (the
  pushbuild CSVs of 6 Nov) for GA, NC, IA, OH and MN. County vote totals are
  identical in 484 of 530 counties and the Republican share is within 0.5
  points in 523. The larger gaps are a few counties still counting, and four
  North Carolina counties where the pushbuild file appears to have totals
  shifted between neighbouring county names.
- **`sen26_r`, `gov26_r` and `house26_r` are shares of all votes, not
  two-party shares.** Compute two-party as `r / (r + d)` to match the rest of
  the project.

## 1. The paper linking county trade exposure to Trump support

**Autor, Dorn, Hanson and Majlesi (2020), "Importing Political Polarization?
The Electoral Consequences of Rising Trade Exposure", AER 110(10): 3139-3183.**
Counties more exposed to Chinese import competition shifted toward the
Republican presidential candidate, 2000-2016.

- Companion note on Trump specifically: "A Note on the Effect of Rising Trade
  Exposure on the 2016 Presidential Election" (rev. March 2017). It regresses
  the 2000-2016 change in county Republican two-party share on import exposure.
- Paper: https://www.aeaweb.org/doi/10.1257/aer.20170011
- Replication package: https://www.openicpsr.org/openicpsr/project/119547
  (needs a free ICPSR login)
- Same archive, no login: https://www.ddorn.net/data.htm, item [P9]
  `ADHM-PoliticalPolarization-FileArchive.zip` (3.6 MB). The same page has
  county-to-commuting-zone and county-to-congressional-district crosswalks.
- Exposure there is defined on commuting zones and mapped to counties.

**Closest design to ours: Blanchard, Bown and Chor, "Did Trump's Trade War
Impact the 2018 Election?"** (NBER WP 26434; later published, 2024). County
exposure to *retaliatory* tariffs and the 2018 *midterm* House vote. Republican
House candidates lost support in counties more exposed to retaliation.

- Paper: https://www.nber.org/papers/w26434
- Replication files: https://data.nber.org/data-appendix/w26434/
  `Replication_BBC_15Oct19.zip` (8.7 MB, 2019 working-paper version)
- Method: tariff list (HS) -> industry (NAICS) -> county, weighted by County
  Business Patterns employment. County House vote from Dave Leip's Atlas.

**Second candidate for "the paper": Lake and Nie (2023), "The 2020 US
Presidential Election and Trump's Wars on Trade and Health Insurance",
European Journal of Political Economy.** County exposure to the 2018-19 trade
war and Trump's 2020 vote. Per its abstract, US tariff protection raised
Trump's support and foreign retaliation lowered it. The paper itself has not
been read.

Downloaded to `Data/county/lake_nie_2023/` on 2026-11-11: `estimationDataset.dta`
(3 MB) and `regressions_EJPE.do`. The package's other files (Covid mobility
data, shapefiles, figures) were skipped. Checks on the dataset:

- One row per county: 3,112 rows, no duplicate FIPS, 49 states plus DC
  (Alaska is absent). 236 columns, no variable labels.
- 2020 vote totals are 81.13 million Democratic and 74.03 million Republican,
  which equals the official national totals minus Alaska.
- County 2020 margins match an independent source (the 2020 margins in
  `counties.json`, from the tonmcg dataset) within 1 point in 99.9% of counties.
- Tariff exposure: `TS3_US` (US tariffs) and `TS3_R` (retaliation), with
  China-only versions `chn_TS3_US` and `chn_TS3_R`, and farm subsidies
  `agSubs_mfp_pw`. No missing values. `TS3_R` correlates 0.77-0.79 with the
  Blanchard-Bown-Chor retaliation shock, and `TS3_US` 0.41-0.78 with their US
  tariff shocks, so the two papers measure similar but not identical things.
- No Canada-specific shock here; only the Blanchard-Bown-Chor file has one.

- Paper: https://doi.org/10.1016/j.ejpoleco.2022.102338
- Free working-paper version (CESifo WP 8856): https://www.cesifo.org/DocDL/cesifo1_wp8856.pdf
- Replication package (Stata, CC BY 4.0): https://data.mendeley.com/datasets/33jbvtypvv/3

**Two more candidates (found 2026-12-03, not downloaded):**

- Autor, Beck, Dorn and Hanson, "Help for the Heartland? The Employment and
  Electoral Effects of the Trump Tariffs in the United States" (NBER WP 32082,
  2024). Areas more exposed to the 2018-19 US import tariffs voted more for
  Trump in 2020; foreign retaliation only modestly reduced that. Uses commuting
  zones, not counties. https://www.nber.org/papers/w32082 ; August 2024
  version, extended to 2024:
  https://economics.mit.edu/sites/default/files/2024-08/Help_for_the_Heartland_20240815.pdf
- Fetzer and Schwarz (2021), "Tariffs and Politics: Evidence from Trump's Trade
  Wars", Economic Journal 131(636): 1717-1741. Retaliatory tariffs targeted
  counties that swung to Trump in 2016. https://doi.org/10.1093/ej/ueaa122 ;
  free copy: https://wrap.warwick.ac.uk/142997/

## 2. County-level trade exposure

### Our measure: Canada's September 2026 counter-tariffs (built 2026-12-03)

Files in `Data/county/canada_exposure_2026/`, built by
`R_Scripts/3c_build_canada_exposure_2026.R` (method, checks and limits in the
folder's README). It follows Blanchard, Bown and Chor: for each tariffed
product, the tariff increase times 2024 imports from the US; products are
mapped to industries, industries to counties by each county's share of US jobs
in the industry, and the total is divided by residents aged 15-64.

The two orders, both in force 8 September 2026 (Canada Gazette, 23 Sep 2026):

- SOR/2026-186, United States Surtax Order (2026): 21 tariff items at 15%, 172
  at 25% and 142 at 50%, plus 14 Chapter 98-99 items (left out). All new: the
  2025 consumer-goods counter-tariffs were repealed on 1 Sep 2025. The order's
  impact statement says $27.6 billion of imports; 2024 Statistics Canada data
  give C$20.5 billion.
  https://gazette.gc.ca/rp-pr/p2/2026/2026-09-23/html/sor-dors186-eng.html
- SOR/2026-187, amending the steel and aluminum order: 271 items raised from
  25% to 50% (C$14.9 billion of 2024 imports); 23 items stay at 25%.
  https://gazette.gc.ca/rp-pr/p2/2026/2026-09-23/html/sor-dors187-eng.html
- Finance Canada's announced list (629 items) is both orders combined, including
  the 23 steel and aluminum items that stay at 25%:
  https://www.canada.ca/en/department-finance/news/2026/08/list-of-products-from-the-united-states-subject-to-counter-tariffs-effective-september-8-2026.html
- `Data/tariffedImportsByState.csv` is that Finance list applied to 2025
  Statistics Canada data. The script reproduces it within 0.5 points in every
  state (check run 2026-12-03).
- Not counted: the autos counter-tariffs (April 2025) and the 25% steel and
  aluminum rate already in force before September 2026.

Downloaded by the script into `raw/` (not in git):

- Statistics Canada imports by 10-digit product and US state of origin, 2024
  and 2025: https://www150.statcan.gc.ca/n1/pub/71-607-x/71-607-x2021004-eng.htm
- Census export concordance, products to NAICS industries (2024 file):
  https://www.census.gov/foreign-trade/reference/codes/concordance/index.html
- County Business Patterns 2023, county and state files:
  https://www2.census.gov/programs-surveys/cbp/datasets/2023/
- Census county population by age, Vintage 2025 (July 2023 used):
  https://www2.census.gov/programs-surveys/popest/datasets/2020-2025/counties/asrh/

### US tariffs on Canadian goods, 2025-2026 (built 2026-12-14)

`R_Scripts/3d_build_us_tariff_exposure_2026.R` applies the same method to US
tariffs on imports from Canada. Files, tariff rounds, sources, checks and
limits: `Data/county/us_tariff_exposure_2026/README.md`. County controls for
the models: `Data/county/controls_2026/README.md` (script 3e).

Before running models:

- The US measure and Canada's retaliation hit nearly the same counties (rank
  correlation 0.96).
- The Canadian measure counts only the September 2026 increases. Canada's
  original 25% on US steel and aluminum began in March 2025, after the 2024
  election, so a 2024-to-2026 comparison should arguably include it.
- Connecticut drops out of every 2024-to-2026 model: its 2024 votes are by
  planning region and its 2026 votes by old county.

### Other county exposure sources (other tariff rounds)

| Source | What it is | Link |
|---|---|---|
| Brookings (Maxim, Muro, Methkupally, Feb 2025) | County employment in industries hit by **China's** 2025 retaliation, xlsx (192 KB) | https://www.brookings.edu/articles/chinas-retaliatory-tariffs-will-hurt-trump-voting-counties-most/ |
| Brookings (Parilla, Bouchet, Oct 2018) | Jobs exposed to Chinese, EU and NAFTA retaliation, 2018 round, xlsx (212 KB) | https://www.brookings.edu/articles/which-us-communities-are-most-affected-by-chinese-eu-and-nafta-retaliatory-tariffs/ |
| Blanchard-Bown-Chor replication | County retaliatory and US tariff shocks, 2018 round | see above |
| Autor et al. archive | County/commuting-zone China import exposure, 1990s-2000s | see above |
| Washington Post map, 10 Mar 2025 | County jobs exposed to **Canadian and Chinese** counter-tariffs, built on Brookings data. Underlying file not located | https://www.washingtonpost.com/business/2025/03/10/canada-china-tariffs-american-jobs/ |
| Richmond Fed WP 26-08 and Economic Brief 25-12 | County effective **US import** tariff rates for 2025 (protection side, not retaliation) | https://www.richmondfed.org/publications/research/working_papers/2026/wp_26-08 |

The Census Bureau does not publish exports by county and destination; the
ITA metro export series has country detail only for the top 50 metros.

The working-paper draft dates Canada's counter-tariffs to 7 September 2026;
the orders say 8 September.

## 3. County-level 2026 midterm results

States have been certifying since late November, but our combined file
(`county_results_2026_combined.csv`) still uses unofficial counts of 6-9 Nov.
There is no single national race, so "the county vote" means Senate, governor,
or all House races combined.

| Source | Coverage | Link |
|---|---|---|
| civicAPI, as packaged in `jcalepos146/Electoral-Path-2026` | `data/counties.json`: 3,235 county rows with FIPS. 2026 Republican and Democratic shares of all votes (not two-party shares) for House (3,132 counties), Senate (2,465), governor (2,173), plus 2024 and 2020 presidential margins. Our copy: counts as of 9 Nov. Refreshed to 24 Nov counts on 24 Nov (not yet downloaded). Gaps: Alaska, Connecticut, DC | https://github.com/jcalepos146/Electoral-Path-2026 |
| civicAPI directly | Free, no key, attribution required. Does not state its own sources | https://civicapi.org |
| `pushbuild/us-2026-election-results` | One CSV per state straight from state election offices, CC0, as of 6 Nov. 41 states listed; no county rows for AL, CA, DE, IL, MA, NE, NM, NV, NY, OK, SD, VT, WY and only a few counties for KS, MI, NJ, PA, WI. No FIPS column | https://github.com/pushbuild/us-2026-election-results |
| MIT Election Data and Science Lab | Official 2026 precinct returns, repository opened 1 Dec 2026. Seven states by 3 Dec (DE, ID, LA, OK, SC, VT, WY), as parquet files; sum precincts to counties. Usually takes months to complete (its 2024 repo was still being updated in May 2026) | https://github.com/MEDSL/2026-elections-official |
| Heideman, county election results 1990-2024 | House (including counties split between districts), Senate and president by county, 48 states, CC BY 4.0. Gives 2018 and 2022 midterm baselines | https://github.com/pmheideman/us-county-election-results |
| Call the Map | One national county file of 2026 counts (CSV and JSON). Third-party; sources not checked | https://www.callthemap.com/results/data |
| Dave Leip's Atlas | Paid; what Blanchard-Bown-Chor used. No 2026 file listed yet | https://uselectionatlas.org |
| `tonmcg/US_County_Level_Election_Results_08-24` | 2008-2024 presidential by county, for the baseline | https://github.com/tonmcg/US_County_Level_Election_Results_08-24 |

Caveats for the House measure: counties split across districts are summed, and
the Electoral-Path file drops counties in districts one party did not contest.
