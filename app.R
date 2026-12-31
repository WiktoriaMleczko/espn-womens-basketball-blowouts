# Load libraries
library(shiny)
library(dplyr)
library(ggplot2)
library(scales)
library(plotly) # to let me hover for points

# Load the filtered files (filtered in data_prep)
team_filtered  <- readRDS("data/team_filtered.rds")
games_filtered <- readRDS("data/games_filtered.rds")

# One row per team per game, so the explorer can filter by team
games_long <- bind_rows(
  # Creating a home team's view of each game
  games_filtered %>%
    mutate(team = home_display_name,
           opponent = away_display_name,
           team_score = home_score,
           opp_score = away_score) %>%
    select(game_id, season, game_date, team, opponent, team_score, opp_score),
  # Creating an away team's view of the same games
  games_filtered %>%
    mutate(team = away_display_name,
           opponent = home_display_name,
           team_score = away_score,
           opp_score = home_score) %>%
    select(game_id, season, game_date, team, opponent, team_score, opp_score)
) %>%
  # Add a column that tells us if the team won (W) or lost (L) based on score
  mutate(result = if_else(team_score > opp_score, "W", "L"),
         # Add a column that calculates final margin
         margin = team_score - opp_score,
         # TRUE if the final margin is 20+ points
         blowout = abs(margin) >= 20)

# Custom theme
my_theme <- theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(face = "bold", size = 15, color = "#1f2d3d",
                              hjust = 0.5, margin = margin(b = 15)),
    axis.title = element_text(color = "gray25"),
    panel.grid.minor = element_blank(),
    legend.position = "right",
    legend.title = element_blank()
  )

# Defining the User Interface
ui <- fluidPage(
  titlePanel("ESPN Women's College Basketball: Big Leads and Blowouts"),
  
  # Two tabs in the app
  tabsetPanel(
    
    # Tab 1: Blown Leads
    tabPanel("Blown leads",
             div(style = "margin-top: 25px; margin-bottom: 15px;",
                 p("In basketball, a blown lead is when a team builds a big advantage during a game (for example, 15 or more points) and still loses. With this graph you can explore how often that happens for away teams compared with home teams.")
             ),
             sidebarLayout(
               sidebarPanel(
                 # Give directions
                 div(
                   p(strong("Direction:")),
                   p("You may move the sliders to change the lead size and the seasons. You may check or uncheck the boxes to show or hide each team type.")
                 ),
                 
                 # Lead size slider
                 sliderInput("min_lead", "Lead size (points)",
                             min = 15, max = 25, value = 15, step = 1),
                 
                 # Seasons range slider
                 sliderInput("season_range", "Seasons",
                             min = 2016, max = 2025, value = c(2016, 2025),
                             step = 1, sep = ""),
                 
                 # Choose which team types to show
                 checkboxGroupInput("sides", "Team type",
                                    choices = c("Away teams" = "away", "Home teams" = "home"),
                                    selected = c("away", "home")),
                 
                 # Toggle the overall average line
                 checkboxInput("show_avg", "Show overall average", value = TRUE)
               ),
               
               mainPanel(
                 # Interactive chart, hover shows values
                 plotlyOutput("blown_plot", height = "500px"),
                 helpText(strong("Main Finding: "),
                          "On average, away teams blow big leads more often than home teams. For example, at a 15-point lead, away teams lost roughly twice the rate for home teams. This gap holds at bigger leads, though the rates do get noisier because fewer teams qualify."),
                 helpText("Blowouts are when one team wins by a big margin (20+ points). In the next tab, you can explore your favorite team and see if their games in a particular season have been blowout losses or wins."),
                 
                 # Citation to data source
                 helpText(strong("Data:"),
                          "Northwestern University Data Visualization Championship, NCAA Women's College Basketball dataset (Game Data from ESPN), 2016 to 2025.")
               )
             )
    ),
    
    # Tab 2: Explore Individual Teams
    tabPanel("Explore A Team",
             sidebarLayout(
               sidebarPanel(
                 # Season dropdown
                 selectInput("season", "Season",
                             choices = sort(unique(games_long$season), decreasing = TRUE)),
                 # Team dropdown
                 selectInput("team", "Team", choices = NULL),
                 helpText("For this table's purposes, a blowout is a game decided by 20 or more points. Close games are everything else."),
                 
                 # Show all games, only blowouts, or only close games
                 radioButtons("type_pick", "Game type",
                              choices = c("All games" = "all",
                                          "Blowouts only (20+ points)" = "blowout",
                                          "Close games only" = "close"),
                              selected = "all"),
                 
                 # Show all games, only wins, or only losses
                 radioButtons("result_pick", "Result",
                              choices = c("All" = "all",
                                          "Wins" = "W",
                                          "Losses" = "L"),
                              selected = "all")
               ),
               
               mainPanel(
                 # Margin bar chart: one bar per game
                 plotlyOutput("margin_plot", height = "400px"),
                 tableOutput("season_tbl")
               )
             )
    )
  )
)

# Defining the server
server <- function(input, output, session) {
  
  # Rows that pass the lead, side, and season filters
  lead_data <- reactive({
    req(input$sides)
    team_filtered %>%
      filter(largest_lead >= input$min_lead,
             team_home_away %in% input$sides,
             season >= input$season_range[1],
             season <= input$season_range[2])
  })
  
  # Blown rate and lead count by season and side (away or home)
  blown_summary <- reactive({
    lead_data() %>%
      group_by(season, team_home_away) %>%
      summarise(led = n(),
                blown_rate = mean(!team_winner),
                .groups = "drop") %>%
      filter(led >= 30)   # filter out seasons with too few leads
  })
  
  # Overall blown rate
  overall_rate <- reactive({
    lead_data() %>%
      summarise(rate = mean(!team_winner)) %>%
      pull(rate)
  })
  
  # Plot for Blown Leads
  output$blown_plot <- renderPlotly({
    d <- blown_summary()
    
    # One line per side, with hover text for rate and lead count
    blown_chart <- ggplot(d, aes(x = season, y = blown_rate,
                                 color = team_home_away, group = team_home_away,
                                 text = paste0("Season: ", season,
                                               "<br>Blown rate: ", percent(blown_rate, accuracy = 0.1),
                                               "<br>Leads: ", led))) +
      geom_line() +
      geom_point() +
      # Pink for away, aqua for home
      scale_color_manual(values = c(away = "#e75480", home = "#2bb8b0"),
                         labels = c(away = "Away", home = "Home"),
                         name = "Team type") +
      scale_x_continuous(breaks = 2016:2025) +
      scale_y_continuous(labels = percent, limits = c(0, NA)) +
      labs(title = paste0("Blown Lead Rate vs. Team Type<br>",
                          "<span style='font-size:12px;font-weight:normal;'>",
                          "Share of teams that held a ", input$min_lead,
                          "+ point lead and still lost, by season</span>"),
           x = "Season", y = "Blown Lead Rate") +
      my_theme
    
    # Dashed line for the overall rate
    if (input$show_avg) {
      blown_chart <- blown_chart +
        geom_hline(yintercept = overall_rate(),
                   linetype = "dashed", color = "gray40")
    }
    
    # Interactive version with hover text
    ggplotly(blown_chart, tooltip = "text") %>%
      config(displayModeBar = FALSE)
  })
  
  # Explorer: refill the team dropdown when the season changes
  observeEvent(input$season, {
    team_choices <- games_long %>%
      filter(season == input$season) %>%
      distinct(team) %>%
      arrange(team) %>%
      pull(team)
    updateSelectInput(session, "team", choices = team_choices)
  })
  
  # All games for the chosen team in the chosen season
  team_games <- reactive({
    req(input$season, input$team)
    games_long %>%
      filter(season == input$season, team == input$team) %>%
      arrange(game_date)
  })
  
  # Games for the chart and table, after the same two radio buttons
  filtered_games <- reactive({
    games_shown <- team_games()
    if (input$type_pick == "blowout") games_shown <- filter(games_shown, blowout)
    if (input$type_pick == "close")   games_shown <- filter(games_shown, !blowout)
    if (input$result_pick != "all")   games_shown <- filter(games_shown, result == input$result_pick)
    games_shown
  })
  
  # Margin bars: up for wins, down for losses, darker color for blowouts
  output$margin_plot <- renderPlotly({
    games_with_kind <- filtered_games() %>%
      mutate(kind = case_when(
        blowout & result == "W" ~ "Blowout win",
        blowout & result == "L" ~ "Blowout loss",
        result == "W"           ~ "Win",
        TRUE                    ~ "Loss"),
        hover_text = paste0(format(game_date, "%b %d"), " vs ", opponent,
                            "<br>Score: ", team_score, "-", opp_score))
    
    margin_chart <- ggplot(games_with_kind,
                           aes(x = game_date, y = margin, fill = kind, text = hover_text)) +
      geom_col() +
      geom_hline(yintercept = 0, color = "gray40") +
      scale_fill_manual(values = c("Win" = "#f4a6c8", "Blowout win" = "#e75480",
                                   "Loss" = "#9fe0db", "Blowout loss" = "#2bb8b0"),
                        name = NULL) +
      labs(title = paste(input$team, input$season, "final margin by game"),
           x = "Game date", y = "Points (team minus opponent)") +
      my_theme
    
    ggplotly(margin_chart, tooltip = "text") %>%
      config(displayModeBar = FALSE)
  })
  
  # Table of the team's games, using the same filtered games as the chart
  output$season_tbl <- renderTable({
    filtered_games() %>%
      mutate(Date = format(game_date, "%b %d, %Y"),
             Score = paste0(team_score, "-", opp_score),
             Margin = as.integer(margin),
             Blowout = if_else(blowout, "Yes", "No")) %>%
      select(Date, Opponent = opponent, Score, Margin, Result = result, Blowout)
  })
}

shinyApp(ui, server)