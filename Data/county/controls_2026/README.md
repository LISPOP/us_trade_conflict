# County controls

Built by `R_Scripts/3e_build_county_controls.R` on 2026-12-14. Mirrors section
2.5 of Blanchard, Bown and Chor (2024). `county_controls_2026.csv` has one row
per county (3,144). `l_` is the latest pre-election level, `d_` the change
since the earlier period. Shares run from 0 to 1. `raw/` is not in git.

| Variables | Definition | Level | Change since | Source |
|---|---|---|---|---|
| `age25_34` ... `age65up` | Share of residents | July 2024 | July 2020 | Census estimates |
| `female`, `black`, `white_nh`, `hispanic` | Share of residents; `black` is Black alone, `white_nh` is White alone, not Hispanic | July 2024 | July 2020 | Census estimates |
| `less_hs`, `some_college` | Share of adults 25+: no high school diploma; some college or more | 2020-24 | 2016-20 | ACS, B15003 |
| `unemployment` | Share of the labor force | 2020-24 | 2016-20 | ACS, B23025 |
| `log_income` | Log of mean household income | 2020-24 | 2016-20, not inflation-adjusted | ACS, B19025 / B11001 |
| `emp_ag`, `emp_mining`, `emp_mfg` | Share of jobs; services are the rest | 2023 (farms 2022) | 2019 | County Business Patterns; BEA for farms |
| `salt` | State and local taxes per tax return, $1,000 | 2023 | 2019 | IRS |
| `l_urban` | Share of residents in urban areas | 2020 | level only | 2020 Census |

Sources:

- https://www2.census.gov/programs-surveys/popest/datasets/2020-2025/counties/asrh/
- https://www2.census.gov/programs-surveys/acs/summary_file/
- https://www2.census.gov/programs-surveys/cbp/datasets/
- https://apps.bea.gov/regional/downloadzip.cfm (table CAEMP25N)
- https://www.irs.gov/statistics/soi-tax-stats-county-data
- https://www2.census.gov/geo/docs/reference/ua/2020_UA_COUNTY.xlsx

Differences from the paper:

- The paper uses 4th- and 5th-quintile dummies for SALT; make them from `salt`
  when running the models. IRS counts only filers who itemize.
- Farm jobs come from BEA, not the Census of Agriculture, and include owners.
- The two ACS periods share one year, 2020.
- Health insurance (section 2.4 of the paper) is not included.

Missing: changes for Connecticut, which replaced its counties with planning
regions in 2022, and a few values for Kalawao (Hawaii), one Texas county and
two Alaska areas.
