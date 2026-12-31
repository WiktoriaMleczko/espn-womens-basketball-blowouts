# ESPN Women's College Basketball: Big Leads and Blowouts

An interactive Shiny app about how often teams lose big leads, and what one team's season looks like game by game.

## What's in the app

- **Blown leads tab:** Shows how often teams lose after holding a lead of at least 15 points (adjustable from 15 to 25), compared by away and home teams across seasons 2016 to 2025.
- **Explore a team tab:** Pick a season and team to see each game's final margin, marking blowouts (20+ points) and close games, with a table of results.

## Data

Northwestern University Data Visualization Championship's NCAA Women's College Basketball data set. Accessed December 8, 2026.
https://uofi.app.box.com/s/vhbl9evt5aoqyiduq4pkgehm5on9cuaq

The underlying game data originates from ESPN.

Files used: `games.csv` and `team_box.csv`. Place both in the `data/` folder before running `data_prep.R`.

## Files

- `Mleczko_Wiktoria_Final_Project.Rproj`: RStudio project file
- `app.R`: the Shiny app
- `data_prep.R`: filters the original CSVs and saves `.rds` files to `data/`
- `data/`: the input CSVs and the saved `.rds` files the app reads
- `data_exploration.qmd`: checks on lead values, sample sizes, and season coverage
- `written-responses.qmd`: written answers for each visualization

## Requirements

R packages: `shiny`, `dplyr`, `ggplot2`, `scales`, `plotly`, `readr`, `arrow`

Install them with:

```r
install.packages(c("shiny", "dplyr", "ggplot2", "scales", "plotly", "readr", "arrow"))
```

## How to run

1. Open `Mleczko_Wiktoria_Final_Project.Rproj` in RStudio.
2. Make sure `games.csv` and `team_box.csv` are in the `data/` folder.
3. Open `data_prep.R` and run it to create the `.rds` files. Skip this step if the `.rds` files are already in `data/`.
4. Open `app.R` and click **Run App**.

## App Limitations* 
- Lead data: The lead numbers come from ESPN, and they may not match the exact moment a lead happened during the game.
- Patterns, not causes: The charts in the Shiny app show that away teams lose big leads more often. However, this shows a correlation, so we cannot say that playing away is the cause.
- Team strength: This app did not consider how good each team was. Therefore, we are unable to determine whether stronger teams play more home games, which means some of the home-and-away gap could come from team strength rather than venue.
