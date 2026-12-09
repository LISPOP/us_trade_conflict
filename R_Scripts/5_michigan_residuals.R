# ------------------------------------------------------------------
# How is Michigan's Senate race doing relative to the model?
#
# Refits the Senate "Canada share of trade" model from script 3
# (polls since October 1) and plots every poll's residual by state:
# actual rep_diff minus the model's prediction. Positive = the
# Republican is polling better than the model expects given the
# state's Canada trade, incumbency and Trump's 2024 share. Michigan
# (Mike Rogers) is highlighted.
#
# INPUT   Data/polls_tariffs_pres2024.csv   (script 3)
# OUTPUT  Output/michigan_senate_residuals.png
# ------------------------------------------------------------------

suppressMessages({
  library(readr); library(dplyr); library(forcats); library(ggplot2); library(here)
})
here::i_am("R_Scripts/5_michigan_residuals.R")   # root = project, not R_Scripts/

# Same sample and specification as script 3's Senate Canada model
senate <- read_csv(here("Data", "polls_tariffs_pres2024.csv"),
                   show_col_types = FALSE) |>
  filter(start_date > "2026-10-01", chamber == "Senate")

senate_model <- lm(rep_diff ~ canada_share_total_trade + incumbent + rep_2party_2024,
                   data = senate)

# States ordered by their mean residual, so Michigan's rank is visible
senate <- senate |>
  mutate(residual = resid(senate_model),
         michigan = state == "MI") |>
  group_by(state_name) |>
  mutate(mean_residual = mean(residual)) |>
  ungroup() |>
  mutate(state_name = fct_reorder(state_name, mean_residual))

state_means <- distinct(senate, state_name, mean_residual, michigan)

p <- ggplot(senate, aes(residual, state_name, colour = michigan)) +
  geom_vline(xintercept = 0, colour = "grey30", linewidth = 0.4) +
  geom_point(size = 1.6, alpha = 0.6) +
  geom_point(data = state_means, aes(x = mean_residual), shape = 124, size = 5) +
  scale_colour_manual(values = c(`FALSE` = "grey55", `TRUE` = "#D55E00"),
                      guide = "none") +
  labs(title = "Michigan's Republican Senate candidate is polling slightly better than the model predicts",
       subtitle = paste0("Residuals from the Senate model (Canada share of trade), polls since October 1. ",
                         "Dots are polls; bars are state averages.\n",
                         "Positive = Republican polling better than predicted."),
       x = "Actual minus predicted (percentage points)", y = NULL) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(),
        panel.grid.major.y = element_blank(),
        plot.title = element_text(face = "bold", size = 12),
        plot.subtitle = element_text(size = 9, colour = "grey30"),
        plot.title.position = "plot")

ggsave(here("Output", "michigan_senate_residuals.png"), p,
       width = 8, height = 6.5, dpi = 300, bg = "white")

# Michigan numbers for the text
senate |>
  filter(michigan) |>
  summarise(polls = n(),
            mean_rep_2party = round(mean(rep_2party), 1),
            mean_rep_diff   = round(mean(rep_diff), 1),
            predicted       = round(mean(fitted(senate_model)[senate$michigan]), 1),
            mean_residual   = round(mean(residual), 1),
            rank_of_states  = sprintf("%d of %d",
                                      n_distinct(senate$state_name) + 1L -
                                        match("Michigan", levels(senate$state_name)),
                                      n_distinct(senate$state_name)))
