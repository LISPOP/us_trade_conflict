# County exposure to US tariffs on Canadian goods, 2025-2026

Built by `R_Scripts/3d_build_us_tariff_exposure_2026.R` on 2026-12-14; do not
edit the CSVs by hand. Same method as the Canadian measure
(`Data/county/canada_exposure_2026/`), following Blanchard, Bown and Chor
(2024), https://doi.org/10.1016/j.jinteco.2024.103891.

## What it measures

Tariffs the US added between January 2025 and election day (3 November 2026),
by the jobs in each county that make the same kinds of goods. These are jobs
the tariffs **protect**. It does not measure what households pay for Canadian
goods. The paper expects this shock to help Republicans, if anything.

## Files

`county_us_tariff_exposure_2026.csv`: one row per county (3,144). Amounts are
US dollars per resident aged 15-64. (The Canadian measure is in C$.)

- `ts_us`: **main measure**, all rounds in force on 3 Nov 2026. Sum of:
  - `ts_us_metals`: steel, aluminum, copper and products made from them
  - `ts_us_autos`: cars, trucks, buses and parts
  - `ts_us_wood`: lumber, upholstered furniture, kitchen cabinets
  - `ts_us_sec338`: the August 2026 round, 50%, Canada only
  - `ts_us_sec301`: 10% on goods outside USMCA, since July 2026
- `ts_us_ended`: the "fentanyl" tariffs (March 2025 to February 2026) at their
  peak rate. Struck down by the Supreme Court, so not in `ts_us`.
- `ts_us_paid`: a check, using the duty rates customs charged in October 2026.
- `filled_share`: share of `ts_us` from jobs filled in (see the 3c README).
- `farm_jobs`, `farm_jobs_per100`: farm jobs in 2022, owners included, and per
  100 residents aged 15-64.
- `farm_equip_cost`: tariff dollars on Canadian farm machinery, shared out by
  farm jobs. A rough measure of higher costs for farmers; not in `ts_us`.

`us_tariff_items_2026.csv`: one row per tariffed product (10-digit US code):
2024 imports from Canada in US$, share entering under USMCA, and average added
rates (`r232` metals, autos and wood; `r338`; `r301`).

`lists/`: product lists published by US customs (CBP), saved as text.
`raw/`: downloads, not in git; the script fetches them again.

## Tariff rounds

| Round | In force | Rate used | USMCA goods |
|---|---|---|---|
| Fentanyl (IEEPA) | 4 Mar 2025 - 24 Feb 2026 | 35% peak; 10% energy, potash | Exempt |
| Steel, aluminum, copper (Section 232) | since 12 Mar 2025 | 50% metals; 25% or 15% products | Not exempt |
| Cars, trucks, parts, buses (Section 232) | since 3 Apr 2025 | 25%; buses 10% | Parts exempt; vehicles pay on non-US content |
| Lumber, furniture, cabinets (Section 232) | since 14 Oct 2025 | 10% lumber; 25% others | Not exempt |
| Global surcharge (Section 122) | 24 Feb - 24 Jul 2026 | 10%; not used, replaced by the next row | Exempt |
| Forced labor (Section 301) | since 24 Jul 2026 | 10% | Exempt |
| Canada only (Section 338) | since 22 Aug 2026; list changed 15 Sep and 30 Oct | 50%, on top of most others | Not exempt |

Product lists, from CBP messages:

- Section 338, list of 30 Oct 2026: https://content.govdelivery.com/accounts/USDHSCBP/bulletins/430e931
- Metals, list of 8 Jun 2026: https://content.govdelivery.com/accounts/USDHSCBP/bulletins/41aa83d
- Cars: https://content.govdelivery.com/accounts/USDHSCBP/bulletins/3da18a1
- Auto parts: https://content.govdelivery.com/accounts/USDHSCBP/bulletins/3de8cac
- Trucks, buses and parts: https://content.govdelivery.com/accounts/USDHSCBP/bulletins/3f93b75
- Lumber and furniture: https://content.govdelivery.com/accounts/USDHSCBP/bulletins/3f69699
- Forced labor: https://content.govdelivery.com/accounts/USDHSCBP/bulletins/421d887
- Overview of all rounds (EDC, 4 Nov 2026): https://www.edc.ca/content/dam/edc/en/non-premium/export-help-hub/united-states-factsheet.pdf

Other data: US imports by product, with USMCA status and duties (Census),
https://www.census.gov/foreign-trade/data/IMDB.html ; farm jobs (BEA, table
CAEMP25N), https://apps.bea.gov/regional/downloadzip.cfm

## Method

1. Tariff dollars by product: added rate times 2024 US imports from Canada.
   Goods inside and outside USMCA are treated separately, using the 2026 share
   of each product that entered under USMCA.
2. Products go to 3-digit NAICS industries with the Census import table.
3. Each industry's dollars go to counties by their share of US jobs in it.
4. Divide by residents aged 15-64.

Two rates are set from October 2026 duties, not from the law, because US-made
content is exempt and not published: 12.5% for USMCA cars and trucks (about
half US content) and 20% for USMCA construction and lifting machines.

## Was farm equipment tariffed?

Yes. Canadian tractors and harvesters, and some tillage machines, pay 15%
under the metals tariffs. About 54% of the $1.8 billion of farm machinery
imported in 2024 is covered, for about $174 million of tariff. In October
2026 customs charged 5.2% on average, against 0.1% in 2024. Farm **products**
are barely touched: 0.3% of tariff dollars, mostly greenhouse plants.

## Checks (2026-12-14)

- New tariff: US$32.7 billion a year on 2024 trade. Metals 15.4, Section 338
  10.6, autos 5.1, Section 301 1.1, wood 0.7.
- Predicted against charged, October 2026: $1.80 billion against $1.41 billion;
  correlation 0.98 across 4-digit products. The gap is mostly steel and
  aluminum products that qualify for exemptions.
- Legal-rate and rates-paid versions correlate at 0.996 across counties.
- The Section 338 parser finds the changes CBP reported for 30 October: 22
  products removed and 100 added.
- 99.6% of tariff dollars reach a county; 16% come from filled-in jobs.
- Top states: Indiana ($489), Alabama ($343), Wisconsin ($336).

## Limits

- **It overlaps heavily with Canada's retaliation.** Correlation 0.86, or 0.95
  after capping both at the 95th percentile; rank 0.96. In the paper the two
  shocks correlate at 0.40. With state effects and controls the variance
  inflation factor is about 7.5, so a regression will struggle to separate them.
- Storey County, Nevada (2,385 residents aged 15-64 and a large battery plant)
  is an extreme outlier at $14,615. Cap the measure at the 95th percentile, as
  the paper does in a robustness check.
- The import bans of 29 Sep 2026 (packaged alcohol, whey, molasses, large
  motorcycles) are counted at 50%, though a ban is stronger than a tariff.
- Left out: patented drugs, semiconductors, drones and polysilicon, whose
  tariffs depend on details not in trade data. Anti-dumping duties on softwood
  lumber are not new and not counted.
