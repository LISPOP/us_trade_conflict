# County exposure to Canada's September 2026 counter-tariffs

Built by `R_Scripts/3c_build_canada_exposure_2026.R` on 2026-12-03; do not edit
the CSVs by hand. Sources and links: `Data/county_data_sources.md`, section 2.

## Files

`county_exposure_2026.csv`: one row per county (3,144, Census 2023 geography,
so Connecticut has planning regions).

- `pop1564`: residents aged 15-64, July 2023.
- `ts_sept26`: **main measure.** Canadian dollars of new tariff per resident
  aged 15-64. It is the sum of the two columns below.
- `ts_list26`: the part from the new list, SOR/2026-186.
- `ts_steel26`: the part from raising steel and aluminum from 25% to 50%
  (SOR/2026-187).
- `ts_sept26_w2025`: the same as `ts_sept26`, but weighted by 2025 trade instead
  of 2024 (a check).
- `filled_share`: share of the county's tariff dollars that comes from jobs
  filled in because County Business Patterns gives no industry detail there.

`surtax_items_2026.csv`: one row per tariffed product (8-digit Canadian tariff
item).

- `order`: SOR/2026-186 or SOR/2026-187.
- `rate`: the surtax rate after 8 Sep 2026.
- `dtau`: the increase on that date.
- `imports_2024`: Canada's 2024 imports of the item from the US, in C$.

`raw/` holds the downloads; it is not in git, and the script fetches it again
if it is missing.

## Method (Blanchard, Bown and Chor)

1. Tariff dollars by product: the increase on 8 Sep 2026 times Canada's 2024
   imports of that product from the US. The 2024 data are from before the 2025
   counter-tariffs.
2. Products are mapped to 3-digit NAICS industries with the Census export
   concordance, matched on the 6-digit HS code. A product that maps to
   several industries is split equally among them.
3. Each industry's tariff dollars go to counties in proportion to the county's
   share of US jobs in that industry (County Business Patterns 2023).
4. Where CBP gives a county only its manufacturing total, the missing jobs
   (1.04 million of 12.3 million nationally) are split across that county's
   unreported industries, in proportion to the state's unreported jobs in
   each industry.
5. The county total is divided by residents aged 15-64.

## Checks (2026-12-03)

- Tariff lines: 21 at 15%, 172 at 25% and 142 at 50% (SOR/2026-186), plus 271
  steel and aluminum items raised to 50%. 14 Chapter 98-99 items are left out.
- 2024 imports covered: C$20.5 billion on the new list and C$14.9 billion of
  steel and aluminum. Tariff dollars: C$7.25 billion and C$3.74 billion.
- All tariff dollars reach an industry and a county. Industries: primary
  metals 25%, fabricated metals 12%, paper 12%, machinery 10%, then electrical
  equipment, vehicles, electronics, chemicals, plastics and furniture.
- The 2024-weighted and 2025-weighted versions correlate at 0.999.
- Added up to states, the measure correlates:
  - 0.77 with the same measure built from each state's own exports;
  - 0.81 with `Data/tariffedImportsByState.csv` per resident. That file reproduces
    Finance Canada's full list at 2025 values.
- Across counties it correlates 0.66 with Blanchard, Bown and Chor's 2018
  Canada shock (rank correlation 0.78).
- Distribution: median C$46, 90th percentile C$167, maximum C$2,278 (Hancock
  County, KY, an aluminum rolling mill). 256 counties have no jobs in hit
  industries and score 0.
- Top states: Wisconsin and Indiana (C$134 each), Iowa (C$100), Alabama and
  Ohio (C$98), Kentucky (C$92).

## Limits

- It measures direct exposure only, by the industry that makes the product.
  It ignores supply chains, and the farms behind dairy products are not
  counted.
- Jobs are counted where the plant is, but the measure divides by the people
  who live in the county. Small counties with a large plant therefore score
  high.
- 17% of tariff dollars come from filled-in jobs. Over half of the score comes
  from filled-in jobs in 1,450 mostly small counties; `filled_share` flags them.
- Only the increases of 8 Sep 2026 are counted. Canada's original 25% on US
  steel and aluminum (March 2025) and its other 2025 counter-tariffs, most of
  them repealed in September 2025, are not.
- The surtax as written. Remission orders (relief for some importers) and the
  autos counter-tariffs are not counted.
