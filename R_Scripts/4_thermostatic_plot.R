# ------------------------------------------------------------------
# Thermostatic dynamic in House elections, 1950-2022.
#
# Plots, for every midterm, the change in the president's party's
# share of the two-party national House vote since the election two
# years earlier. Bars below zero are losses; the president's party
# has lost share in every midterm since 1950 except 2002.
#
# SOURCE  Brookings, Vital Statistics on Congress, Table 2-2 "Popular
#         Vote and House Seats Won by Party, 1946 - 2024" (2026 ed.):
#   https://www.brookings.edu/wp-content/uploads/2026/04/Chapter-2-Full.pdf
#         Columns used: Democratic and Republican "percentage of all
#         votes". The PDF can't be read without pdftools, so the two
#         columns are typed in below.
#
# OUTPUT  Output/thermostatic_house_vote.png
# ------------------------------------------------------------------

suppressMessages({
  library(dplyr); library(tibble); library(ggplot2); library(here)
})
here::i_am("R_Scripts/4_thermostatic_plot.R")   # root = project, not R_Scripts/

# --- 1. House popular vote (% of all votes) -------------------------
house_vote <- tribble(
  ~year, ~dem,  ~rep,
  1948,  51.6,  45.4,
  1950,  48.9,  48.9,
  1952,  49.2,  49.3,
  1954,  52.1,  47.0,
  1956,  50.7,  48.7,
  1958,  55.5,  43.6,
  1960,  54.4,  44.8,
  1962,  52.1,  47.1,
  1964,  56.9,  42.4,
  1966,  50.5,  48.0,
  1968,  50.0,  48.2,
  1970,  53.0,  44.5,
  1972,  51.7,  46.4,
  1974,  57.1,  40.5,
  1976,  56.2,  42.1,
  1978,  53.4,  44.7,
  1980,  50.4,  48.0,
  1982,  55.2,  43.3,
  1984,  52.1,  47.0,
  1986,  54.5,  44.6,
  1988,  53.3,  45.5,
  1990,  52.9,  45.0,
  1992,  50.8,  45.6,
  1994,  45.4,  52.4,
  1996,  48.5,  48.9,
  1998,  47.1,  48.0,
  2000,  47.0,  47.3,
  2002,  45.0,  49.6,
  2004,  46.6,  49.2,
  2006,  52.0,  45.6,
  2008,  52.9,  42.3,
  2010,  44.8,  51.4,
  2012,  48.3,  46.9,
  2014,  45.5,  50.6,
  2016,  47.3,  48.2,
  2018,  53.2,  44.5,
  2020,  50.0,  47.0,
  2022,  47.4,  50.0,
  2024,  47.2,  49.7
)

# --- 2. President's party at each election --------------------------
# Each president's term runs from the year they took office to the
# next start, so findInterval() gives the president at each November
# election (Johnson took over in Nov 1963, Ford in Aug 1974).
admins <- tribble(
  ~president,   ~party, ~start,
  "Truman",     "D",    1945,
  "Eisenhower", "R",    1953,
  "Kennedy",    "D",    1961,
  "Johnson",    "D",    1963,
  "Nixon",      "R",    1969,
  "Ford",       "R",    1974,
  "Carter",     "D",    1977,
  "Reagan",     "R",    1981,
  "Bush",       "R",    1989,
  "Clinton",    "D",    1993,
  "W. Bush",    "R",    2001,
  "Obama",      "D",    2009,
  "Trump",      "R",    2017,
  "Biden",      "D",    2021,
  "Trump",      "R",    2025
)

# Two-party share removes third parties, as in the poll analysis.
# pres_change = change in the president's party's share since the
# previous election, shown only at midterms.
house_vote <- house_vote |>
  mutate(rep_2party = 100 * rep / (dem + rep),
         midterm    = year %% 4 == 2,
         pres_party = admins$party[findInterval(year, admins$start)],
         pres_share = if_else(pres_party == "R", rep_2party, 100 - rep_2party),
         # same party two years earlier (the presidency may have changed hands)
         prev_share = if_else(pres_party == "R", lag(rep_2party), 100 - lag(rep_2party)),
         pres_change = if_else(midterm, pres_share - prev_share, NA_real_))

# --- 3. Plot ---------------------------------------------------------
# One bar per midterm.
midterms <- filter(house_vote, midterm)

p <- ggplot(midterms, aes(factor(year), pres_change)) +
  geom_col(width = 0.7, fill = "grey30") +
  geom_hline(yintercept = 0, colour = "grey30", linewidth = 0.4) +
  scale_y_continuous(breaks = seq(-10, 2, 2)) +
  labs(title = "Change in House Seat Share of President's Party, 1950-2022",
      # subtitle = "Change in the president's party's share of the two-party House vote since the previous election",
       x = NULL, y = "Percentage points",
       caption = "Source: Brookings, Vital Statistics on Congress, Table 2-2 (2026).") +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(),
        panel.grid.major.x = element_blank(),
        plot.title = element_text(face = "bold"),
        plot.subtitle = element_text(size = 9, colour = "grey30"),
        plot.caption = element_text(size = 8, colour = "grey45"),
        plot.title.position = "plot")

ggsave(here("Output", "thermostatic_house_vote.png"), p,
       width = 9, height = 5, dpi = 300, bg = "white")

# Midterm record for the text
midterms |>
  summarise(midterms = n(),
            pres_party_lost = sum(pres_change < 0),
            mean_change = round(mean(pres_change), 1))
