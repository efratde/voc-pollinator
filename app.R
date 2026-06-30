# VOC-Pollinator Correlation Explorer
# Interactive Shiny App - FIXED VERSION 2

library(shiny)
library(tidyverse)
library(DT)

# ============================================
# DATA LOADING
# ============================================

# Load data - use parent directory paths
df <- read.csv("cleaned_voc_pollinator_data.csv", check.names = FALSE)
voc_info <- read.csv("voc_info.csv", check.names = FALSE)
corr_overall <- read.csv("correlations_overall.csv", check.names = FALSE)
corr_species <- read.csv("correlations_by_species.csv", check.names = FALSE)
corr_dom <- read.csv("correlations_by_domestication.csv", check.names = FALSE)
corr_class <- read.csv("correlations_by_voc_class.csv", check.names = FALSE)

# FIX: Convert Python True/False strings to R logical
corr_overall$Sig_raw <- corr_overall$Sig_raw == "True"
corr_overall$Sig_FDR <- corr_overall$Sig_FDR == "True"
corr_species$Sig_FDR <- corr_species$Sig_FDR == "True"
corr_dom$Sig_FDR <- corr_dom$Sig_FDR == "True"
corr_class$Sig_FDR <- corr_class$Sig_FDR == "True"

# Get unique values for filters
voc_classes <- sort(unique(voc_info$Class))
species_list <- sort(unique(df$Sample))
pollinator_list <- unique(corr_overall$Pollinator)
time_periods <- unique(corr_overall$Time_Period)

# Get VOC column names that actually exist in df
voc_names_in_data <- intersect(voc_info$VOC, colnames(df))

# ============================================
# UI
# ============================================

ui <- fluidPage(

  titlePanel("VOC-Pollinator Correlation Explorer"),

  tabsetPanel(

    # TAB 1: Overall Correlations
    tabPanel("Overall Correlations",
             sidebarLayout(
               sidebarPanel(
                 h4("Filters"),
                 selectInput("class_filter", "VOC Class:",
                             choices = c("All", voc_classes),
                             selected = "All"),
                 selectInput("pol_filter", "Pollinator:",
                             choices = c("All", pollinator_list),
                             selected = "All"),
                 selectInput("time_filter", "Time Period:",
                             choices = c("All", time_periods),
                             selected = "All"),
                 checkboxInput("sig_only", "Show significant only (FDR < 0.05)", TRUE),
                 sliderInput("r_threshold", "Minimum |r|:",
                             min = 0, max = 0.8, value = 0, step = 0.1),
                 hr(),
                 h4("Summary"),
                 textOutput("n_correlations"),
                 textOutput("n_significant")
               ),
               mainPanel(
                 h4("Correlation Table"),
                 DTOutput("corr_table"),
                 hr(),
                 h4("Scatter Plot"),
                 p("Select a row in the table above to see the scatter plot"),
                 plotOutput("scatter_plot", height = "400px")
               )
             )
    ),

    # TAB 2: VOC Class Analysis
    tabPanel("VOC Class Heatmap",
             sidebarLayout(
               sidebarPanel(
                 h4("Class-Level Analysis"),
                 p("This shows correlations between aggregated VOC classes and pollinator types."),
                 selectInput("heatmap_pol_subset", "Pollinator Subset:",
                             choices = c("All", "Total Only", "Morning", "Early Afternoon", "Late Afternoon"),
                             selected = "All")
               ),
               mainPanel(
                 plotOutput("class_heatmap", height = "500px"),
                 hr(),
                 h4("Significant Class Correlations"),
                 DTOutput("class_sig_table")
               )
             )
    ),

    # TAB 3: Species Comparison
    tabPanel("By Species",
             sidebarLayout(
               sidebarPanel(
                 h4("Species-Specific Analysis"),
                 selectInput("species_select", "Select Species:",
                             choices = species_list,
                             selected = species_list[1]),
                 selectInput("species_class", "VOC Class:",
                             choices = c("All", voc_classes),
                             selected = "All"),
                 checkboxInput("species_sig", "Significant only", TRUE)
               ),
               mainPanel(
                 h4("Correlation Summary"),
                 verbatimTextOutput("species_summary"),
                 h4("Top Correlations"),
                 DTOutput("species_table"),
                 hr(),
                 plotOutput("species_plot", height = "400px")
               )
             )
    ),

    # TAB 4: Domestication
    tabPanel("Wild vs Domesticated",
             sidebarLayout(
               sidebarPanel(
                 h4("Domestication Comparison"),
                 selectInput("dom_select", "Select:",
                             choices = c("Both", "Wild", "Domesticated"),
                             selected = "Both"),
                 selectInput("dom_class", "VOC Class:",
                             choices = c("All", voc_classes),
                             selected = "All")
               ),
               mainPanel(
                 plotOutput("dom_dist_plot", height = "400px"),
                 hr(),
                 h4("Top Correlations"),
                 DTOutput("dom_table")
               )
             )
    ),

    # TAB 5: Individual VOC Explorer
    tabPanel("VOC Explorer",
             sidebarLayout(
               sidebarPanel(
                 h4("Explore Individual VOCs"),
                 selectInput("voc_select", "Select VOC:",
                             choices = voc_names_in_data,
                             selected = voc_names_in_data[1]),
                 selectInput("voc_pol", "Pollinator:",
                             choices = c("total_visits", "total_honeybee", "total_bumblebee",
                                         "total_solitary", "total_butterfly",
                                         "morning_total", "morning_honeybee",
                                         "early_total", "early_honeybee",
                                         "late_total", "late_honeybee"),
                             selected = "total_visits"),
                 selectInput("voc_color", "Color by:",
                             choices = c("Species" = "Sample",
                                         "Domestication" = "Domestication",
                                         "None" = "none"),
                             selected = "Sample")
               ),
               mainPanel(
                 verbatimTextOutput("voc_info_text"),
                 plotOutput("voc_scatter", height = "400px"),
                 hr(),
                 h4("This VOC's correlations with all pollinators:"),
                 DTOutput("voc_all_corr")
               )
             )
    )

  )
)

# ============================================
# SERVER
# ============================================

server <- function(input, output, session) {

  # ---- TAB 1: Overall Correlations ----

  filtered_corr <- reactive({
    data <- corr_overall

    if (input$class_filter != "All") {
      data <- data[data$Class == input$class_filter, ]
    }
    if (input$pol_filter != "All") {
      data <- data[data$Pollinator == input$pol_filter, ]
    }
    if (input$time_filter != "All") {
      data <- data[data$Time_Period == input$time_filter, ]
    }
    if (input$sig_only) {
      data <- data[data$Sig_FDR == TRUE, ]
    }
    data <- data[abs(data$Spearman_r) >= input$r_threshold, ]

    data[order(-abs(data$Spearman_r)), ]
  })

  output$n_correlations <- renderText({
    paste("Correlations shown:", nrow(filtered_corr()))
  })

  output$n_significant <- renderText({
    paste("Significant (FDR<0.05):", sum(filtered_corr()$Sig_FDR, na.rm = TRUE))
  })

  output$corr_table <- renderDT({
    filtered_corr() %>%
      select(VOC, Class, Pollinator, Time_Period, Spearman_r, p_value, FDR) %>%
      datatable(selection = 'single', options = list(pageLength = 15)) %>%
      formatRound(columns = c("Spearman_r", "p_value", "FDR"), digits = 4)
  })

  output$scatter_plot <- renderPlot({
    sel <- input$corr_table_rows_selected
    if (is.null(sel) || length(sel) == 0) {
      plot.new()
      text(0.5, 0.5, "Click a row in the table to see scatter plot", cex = 1.5)
      return()
    }

    row_data <- filtered_corr()[sel, ]
    voc <- as.character(row_data$VOC)
    pol <- as.character(row_data$Pollinator)

    # Check if columns exist
    if (!(voc %in% colnames(df)) || !(pol %in% colnames(df))) {
      plot.new()
      text(0.5, 0.5, "Column not found in data", cex = 1.5)
      return()
    }

    x_vals <- df[[voc]]
    y_vals <- df[[pol]]
    species <- df$Sample

    # Remove NAs
    valid <- !is.na(x_vals) & !is.na(y_vals)

    plot(x_vals[valid], y_vals[valid],
         col = as.factor(species[valid]),
         pch = 19, cex = 1.2,
         xlab = substr(voc, 1, 50),
         ylab = pol,
         main = paste0("r = ", round(row_data$Spearman_r, 3), ", FDR = ", signif(row_data$FDR, 3)))

    # Add regression line
    if (sum(valid) > 2) {
      abline(lm(y_vals[valid] ~ x_vals[valid]), col = "red", lwd = 2)
    }

    legend("topright", legend = levels(as.factor(species)),
           col = 1:length(unique(species)), pch = 19, cex = 0.8)
  })

  # ---- TAB 2: Class Heatmap ----

  output$class_heatmap <- renderPlot({
    data <- corr_class

    if (input$heatmap_pol_subset == "Total Only") {
      data <- data[grepl("total", data$Pollinator), ]
    } else if (input$heatmap_pol_subset == "Morning") {
      data <- data[grepl("morning", data$Pollinator), ]
    } else if (input$heatmap_pol_subset == "Early Afternoon") {
      data <- data[grepl("early", data$Pollinator), ]
    } else if (input$heatmap_pol_subset == "Late Afternoon") {
      data <- data[grepl("late", data$Pollinator), ]
    }

    # Create matrix for heatmap
    mat <- data %>%
      select(VOC_Class, Pollinator, Spearman_r) %>%
      pivot_wider(names_from = Pollinator, values_from = Spearman_r) %>%
      column_to_rownames("VOC_Class") %>%
      as.matrix()

    # Simple heatmap
    heatmap(mat, scale = "none",
            col = colorRampPalette(c("red", "white", "blue"))(50),
            margins = c(12, 10),
            main = "VOC Class - Pollinator Correlations")
  })

  output$class_sig_table <- renderDT({
    corr_class %>%
      filter(Sig_FDR == TRUE) %>%
      arrange(desc(abs(Spearman_r))) %>%
      select(VOC_Class, Pollinator, Spearman_r, FDR) %>%
      datatable(options = list(pageLength = 10)) %>%
      formatRound(columns = c("Spearman_r", "FDR"), digits = 4)
  })

  # ---- TAB 3: Species ----

  species_data <- reactive({
    data <- corr_species[corr_species$Species == input$species_select, ]
    if (input$species_class != "All") {
      data <- data[data$Class == input$species_class, ]
    }
    if (input$species_sig) {
      data <- data[data$Sig_FDR == TRUE, ]
    }
    data[order(-abs(data$Spearman_r)), ]
  })

  output$species_summary <- renderPrint({
    data <- species_data()
    cat("Species:", input$species_select, "\n")
    cat("Correlations shown:", nrow(data), "\n")
    cat("Significant (FDR<0.05):", sum(data$Sig_FDR, na.rm = TRUE), "\n")
    if (nrow(data) > 0) {
      cat("Mean r:", round(mean(data$Spearman_r, na.rm = TRUE), 3), "\n")
    }
  })

  output$species_table <- renderDT({
    data <- species_data()
    if (nrow(data) == 0) {
      return(datatable(data.frame(Message = "No data for selected filters")))
    }
    data %>%
      head(30) %>%
      select(VOC, Class, Pollinator, Spearman_r, FDR) %>%
      datatable(options = list(pageLength = 10)) %>%
      formatRound(columns = c("Spearman_r", "FDR"), digits = 4)
  })

  output$species_plot <- renderPlot({
    data <- species_data()
    if (nrow(data) == 0) {
      plot.new()
      text(0.5, 0.5, "No data for selected filters", cex = 1.5)
      return()
    }

    # Aggregate by pollinator for cleaner plot
    agg_data <- aggregate(Spearman_r ~ Pollinator, data = data, FUN = mean)
    agg_data <- agg_data[order(agg_data$Spearman_r), ]

    par(mar = c(5, 12, 4, 2))
    barplot(agg_data$Spearman_r,
            names.arg = agg_data$Pollinator,
            horiz = TRUE, las = 1,
            main = paste("Mean Correlation by Pollinator -", input$species_select),
            xlab = "Mean Spearman r",
            col = ifelse(agg_data$Spearman_r > 0, "steelblue", "coral"))
    abline(v = 0, lty = 2)
  })

  # ---- TAB 4: Domestication ----

  dom_data <- reactive({
    data <- corr_dom
    if (input$dom_select != "Both") {
      data <- data[data$Domestication == input$dom_select, ]
    }
    if (input$dom_class != "All") {
      data <- data[data$Class == input$dom_class, ]
    }
    data
  })

  output$dom_dist_plot <- renderPlot({
    data <- dom_data()

    if (input$dom_select == "Both") {
      par(mfrow = c(1, 2))
      hist(data$Spearman_r[data$Domestication == "Wild"],
           breaks = 30, col = "coral", main = "Wild",
           xlab = "Spearman r", xlim = c(-1, 1))
      abline(v = 0, lty = 2)
      hist(data$Spearman_r[data$Domestication == "Domesticated"],
           breaks = 30, col = "steelblue", main = "Domesticated",
           xlab = "Spearman r", xlim = c(-1, 1))
      abline(v = 0, lty = 2)
      par(mfrow = c(1, 1))
    } else {
      hist(data$Spearman_r, breaks = 30,
           col = ifelse(input$dom_select == "Wild", "coral", "steelblue"),
           main = input$dom_select, xlab = "Spearman r")
      abline(v = 0, lty = 2)
    }
  })

  output$dom_table <- renderDT({
    data <- dom_data()
    sig_data <- data[data$Sig_FDR == TRUE, ]
    if (nrow(sig_data) == 0) {
      return(datatable(data.frame(Message = "No significant correlations for selected filters")))
    }
    sig_data %>%
      arrange(desc(abs(Spearman_r))) %>%
      head(30) %>%
      select(Domestication, VOC, Class, Pollinator, Spearman_r, FDR) %>%
      datatable(options = list(pageLength = 10)) %>%
      formatRound(columns = c("Spearman_r", "FDR"), digits = 4)
  })

  # ---- TAB 5: VOC Explorer ----

  output$voc_info_text <- renderPrint({
    voc <- input$voc_select
    voc_class <- voc_info$Class[voc_info$VOC == voc]
    if (length(voc_class) == 0) voc_class <- "Unknown"
    cat("VOC:", voc, "\n")
    cat("Class:", voc_class[1], "\n")
  })

  output$voc_scatter <- renderPlot({
    voc <- input$voc_select
    pol <- input$voc_pol

    # Check columns exist
    if (!(voc %in% colnames(df))) {
      plot.new()
      text(0.5, 0.5, paste("VOC column not found:", substr(voc, 1, 30)), cex = 1.2)
      return()
    }
    if (!(pol %in% colnames(df))) {
      plot.new()
      text(0.5, 0.5, paste("Pollinator column not found:", pol), cex = 1.2)
      return()
    }

    x_vals <- df[[voc]]
    y_vals <- df[[pol]]
    valid <- !is.na(x_vals) & !is.na(y_vals)

    if (input$voc_color == "none") {
      plot(x_vals[valid], y_vals[valid],
           pch = 19, col = "steelblue",
           xlab = substr(voc, 1, 50), ylab = pol,
           main = paste(substr(voc, 1, 40), "vs", pol))
    } else {
      color_var <- df[[input$voc_color]][valid]
      plot(x_vals[valid], y_vals[valid],
           pch = 19, col = as.factor(color_var),
           xlab = substr(voc, 1, 50), ylab = pol,
           main = paste(substr(voc, 1, 40), "vs", pol))
      legend("topright", legend = levels(as.factor(color_var)),
             col = 1:length(unique(color_var)), pch = 19, cex = 0.8)
    }

    if (sum(valid) > 2) {
      abline(lm(y_vals[valid] ~ x_vals[valid]), col = "red", lwd = 2)
    }
  })

  output$voc_all_corr <- renderDT({
    voc <- input$voc_select
    data <- corr_overall[corr_overall$VOC == voc, ]
    if (nrow(data) == 0) {
      return(datatable(data.frame(Message = "No correlation data for this VOC")))
    }
    data %>%
      select(Pollinator, Time_Period, Spearman_r, p_value, FDR, Sig_FDR) %>%
      arrange(desc(abs(Spearman_r))) %>%
      datatable(options = list(pageLength = 10)) %>%
      formatRound(columns = c("Spearman_r", "p_value", "FDR"), digits = 4)
  })

}

# Run app
shinyApp(ui = ui, server = server)
