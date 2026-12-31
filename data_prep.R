# Load libraries
library(dplyr)
library(arrow) # to open the 6 GB file
library(readr)

# Load datasets
games <- read_csv("data/games.csv")
team_box <- read_csv("data/team_box.csv")

# --------------------------------------------------------------------
# CHECK 1: Are the largest_lead values plausible? 
# Question: Can a team's largest lead exceed its own final score?
# Decision: keep largest_lead <= team_score in data_prep.R
team_box %>%
  filter(!is.na(largest_lead)) %>%
  summarise(
    over_100 = sum(largest_lead > 100),
    over_own_score = sum(largest_lead > team_score)
  )

# CHECK 2: How many leads per season? 
# Question: Are early seasons large enough to trust?
# Decision: start the analysis in 2016, 2026 is an incomplete season (ends in April)
lead_season %>%
  select(season, team_home_away, led_15_plus, blown_rate) %>%
  print(n = 50)

# --------------------------------------------------------------------
# Filtering the game dataset to only include games from 2016 to 2025
# Prior to 2016, the sample-size among the datasets were very different + play_by_play dataset also started using different scoring tactics in 2014
# 2026 is an incomplete season (data wise) so for simplicity filtered out 
team_filtered <- team_box %>%
  filter(season >= 2016, season <= 2025,
         # Removing rows where ESPN did not record a lead (removes around ~25% of games)
         !is.na(largest_lead),
         # Accounts for unrealistic values (lead cannot exceed final score)
         largest_lead <= team_score) %>%
  select(game_id, season, team_home_away, team_winner, largest_lead, team_display_name)

# Saving this as a dataset
saveRDS(team_filtered, "data/team_filtered.rds")

# Filtering the games dataset
games_filtered <- games %>%
  filter(status_type_completed,
         !is.na(home_score), !is.na(away_score),
         season >= 2016, season <= 2025)

# Saving this as a dataset
saveRDS(games_filtered, "data/games_filtered.rds")
