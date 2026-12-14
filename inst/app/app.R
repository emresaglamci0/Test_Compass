# TestCompass wizard. Thin layer: collects input and calls core functions only.
library(shiny)
library(testcompass)

# Every label is a textOutput filled by tr(), so switching language never rebuilds inputs.
label_keys <- character()
L <- function(key) {
  label_keys <<- c(label_keys, key)
  textOutput(paste0("lbl", length(label_keys)), inline = TRUE)
}
steps <- c("data", "design", "assume", "result")
yes_no <- function(id, label) {
  radioButtons(id, label, choiceNames = list(L("ui_yes"), L("ui_no")),
               choiceValues = c("yes", "no"), inline = TRUE)
}

app_mark <- function(size) {
  tags$img(src = "testcompass.svg", alt = "", width = size, height = size)
}

panel_card <- function(title, ..., class = NULL) {
  tags$section(class = c("hl-card", class),
    h2(class = "hl-card-title", L(title)),
    div(class = "hl-card-body", ...))
}

wizard_page <- function(id, title, hint, ...) {
  tabPanelBody(id,
    tags$header(class = "hl-page-heading",
      h1(tabindex = "-1", L(title)), p(L(hint))),
    ...)
}

about_page <- function() {
  package <- utils::packageDescription("testcompass")
  version <- package$Version
  license <- sub(" \\+ file .*$", "", package$License)
  contact <- function(name, email) {
    tags$li(strong(name), tags$a(href = paste0("mailto:", email), email))
  }

  tabPanelBody("about",
    tags$header(class = "hl-page-heading hl-about-hero",
      div(class = "hl-about-heading", app_mark(55),
        div(h1(tabindex = "-1", L("about_title")), p(L("about_intro")))),
      actionButton("go_analysis", L("about_back"), icon = icon("arrow-left"))),
    div(class = "hl-grid hl-about-grid",
      panel_card("about_developers",
        tags$ul(class = "hl-about-developers-list",
          contact("Emre Sağlamcı", "emresaglamci0@gmail.com"),
          contact("Abdullah Faruk Kılıç", "afarukkilic@trakya.edu.tr")),
        class = "hl-about-developers"),
      panel_card("about_version_license",
        tags$dl(class = "hl-about-details",
          tags$dt(L("about_version")), tags$dd(version),
          tags$dt(L("about_license")), tags$dd(license)),
        class = "hl-about-version"),
      panel_card("about_how_to_cite",
        p(class = "hl-about-citation-text", textOutput("about_reference", inline = TRUE)),
        class = "hl-about-citation")))
}

theme_choices <- function(lang) {
  values <- c("light", "academic", "dark")
  stats::setNames(values, vapply(paste0("theme_", values), tr, "", lang = lang))
}

ui <- function(request) {
  label_keys <<- character()
  initial_lang <- getShinyOption("testcompass.lang", "en")
  comparison <- "input.analysis_kind == 'compare'"
  association <- "input.analysis_kind == 'chisq' || input.analysis_kind == 'cor'"
  regression <- "input.analysis_kind == 'reg'"
  correlation <- "input.analysis_kind == 'cor'"
  fluidPage(
    title = tr("app_title", initial_lang),
    tags$head(
      tags$link(rel = "icon", type = "image/svg+xml", href = "testcompass.svg"),
      tags$link(rel = "stylesheet", href = "modern.css"),
      tags$script(src = "modern.js")),
    div(class = "hl-shell",
      tags$aside(class = "hl-sidebar",
        div(class = "hl-brand", app_mark(44), div(
          strong(tr("app_title", initial_lang)), tags$small(L("modern_tagline")))),
        tags$nav(class = "hl-workflow", `aria-labelledby` = "workflow-label",
          p(id = "workflow-label", class = "hl-workflow-label", L("workflow_label")),
          lapply(seq_along(steps), function(i)
            tags$button(type = "button", class = if (i == 1) "hl-step active" else "hl-step",
              `data-step` = i, `aria-current` = if (i == 1) "step" else NULL,
              span(class = "hl-step-num", `aria-hidden` = "true", i),
              L(paste0("nav_", steps[i]))))),
        tags$nav(class = "hl-utility", `aria-labelledby` = "about-nav-label",
          tags$button(id = "go_about", type = "button", class = "hl-step action-button",
            span(class = "hl-step-num", icon("circle-info"), `aria-hidden` = "true"),
            span(id = "about-nav-label", L("nav_about"))))),
      tags$main(class = "hl-main",
        div(class = "hl-topbar",
          uiOutput("data_status", class = "hl-status", `aria-live` = "polite"),
          div(class = "hl-tools",
            selectInput("lang", L("ui_language"), c(English = "en", "Türkçe" = "tr"),
                        selected = initial_lang, selectize = FALSE),
            selectInput("theme", L("modern_theme"), theme_choices(initial_lang),
                        selectize = FALSE),
            actionButton("browser", L("modern_browser"), icon = icon("arrow-up-right-from-square")))),
        tabsetPanel(id = "wizard", type = "hidden",
          wizard_page("data", "page_data", "modern_data_hint",
            div(class = "hl-grid hl-data-grid",
              panel_card("card_import",
                div(class = "hl-upload",
                  span(class = "hl-tile-icon", icon("file-arrow-up")),
                  fileInput("file", L("file_label"), accept = c(".xlsx", ".xls", ".csv", ".sav", ".dat"),
                            buttonLabel = tr("file_browse", initial_lang),
                            placeholder = tr("file_placeholder", initial_lang)),
                  p(class = "hl-muted", ".xlsx · .xls · .csv · .sav · .dat")),
                conditionalPanel("output.ext == 'xlsx' || output.ext == 'xls'",
                  numericInput("sheet", L("ui_sheet"), 1, min = 1, step = 1)),
                conditionalPanel("output.ext == 'csv' || output.ext == 'dat'",
                  radioButtons("sep", L("ui_sep"), inline = TRUE,
                               choiceNames = list(L("ui_sep_auto"), ",", ";", L("ui_sep_tab")),
                               choiceValues = c("auto", ",", ";", "\t")),
                  radioButtons("dec", L("ui_dec"), inline = TRUE,
                               choiceNames = list(L("ui_sep_auto"), ".", ","),
                               choiceValues = c("auto", ".", ",")))),
              panel_card("ui_preview",
                uiOutput("preview_meta"),
                div(class = "hl-table-scroll", tableOutput("preview")))),
            div(class = "hl-example",
              span(class = "hl-tile-icon", icon("flask")),
              div(class = "hl-example-copy",
                strong(L("example_title")), p(L("example_description"))),
              actionButton("demo", L("modern_demo"), icon = icon("play")))),
          wizard_page("design", "page_design", "modern_design_hint",
            div(class = "hl-grid hl-design-grid",
              panel_card("card_design",
                radioButtons("analysis_kind", L("lbl_analysis_kind"),
                             choiceNames = list(L("analysis_compare"), L("analysis_chisq"), L("analysis_cor"), L("analysis_reg")),
                             choiceValues = c("compare", "chisq", "cor", "reg")),
                conditionalPanel(comparison,
                  radioButtons("design", L("ui_design"),
                               choiceNames = list(L("design_one"), L("design_two"), L("design_k")),
                               choiceValues = c("one", "two", "k"))),
                yes_no("indep", textOutput("independence_question", inline = TRUE)),
                conditionalPanel(comparison, helpText(L("ui_indep_help"))),
                conditionalPanel(correlation, helpText(L("ui_cor_indep_help"))),
                conditionalPanel(regression, helpText(L("ui_reg_indep_help"))),
                conditionalPanel("input.indep == 'no'",
                  div(class = "alert alert-danger", textOutput("independence_warning", inline = TRUE)))),
              conditionalPanel("input.indep == 'yes'",
                panel_card("card_variables",
                  conditionalPanel(comparison,
                    conditionalPanel("input.design != 'one'",
                      radioButtons("paired", L("ui_paired_q"),
                                   choiceNames = list(L("ui_paired_no"), L("ui_paired_yes")),
                                   choiceValues = c("no", "yes"))),
                    conditionalPanel("input.design == 'one' || input.paired == 'no'",
                      selectInput("y", L("ui_var"), NULL)),
                    conditionalPanel("input.design == 'one'", numericInput("mu", L("ui_mu"), 0)),
                    conditionalPanel("input.design != 'one' && input.paired == 'no'",
                      selectInput("group", L("ui_group"), NULL)),
                    conditionalPanel("input.design != 'one' && input.paired == 'yes'",
                      selectInput("measures", L("ui_measures"), NULL, multiple = TRUE))),
                  conditionalPanel(association,
                    conditionalPanel("input.analysis_kind == 'chisq'", helpText(L("chi_vars_hint"))),
                    conditionalPanel(correlation, helpText(L("cor_vars_hint"))),
                    selectInput("assoc_x", L("assoc_x"), NULL),
                    selectInput("assoc_y", L("assoc_y"), NULL),
                    conditionalPanel(correlation,
                      radioButtons("corr_method", L("cor_method"),
                                   choiceNames = list(L("cor_auto"), L("cor_pearson"), L("cor_spearman")),
                                   choiceValues = c("auto", "pearson", "spearman"), inline = TRUE))),
                  conditionalPanel(regression,
                    helpText(L("reg_vars_hint")),
                    selectInput("reg_y", L("reg_outcome"), NULL),
                    selectInput("reg_x", L("reg_predictors"), NULL, multiple = TRUE)))))),
          wizard_page("assume", "page_assume", "modern_assume_hint",
            conditionalPanel(comparison,
              panel_card("nrm_title",
                div(class = "hl-table-scroll", tableOutput("nrm_table")),
                uiOutput("nrm_notes")),
              conditionalPanel("output.show_levene",
                panel_card("ui_levene_title",
                  textOutput("levene"), yes_no("equal", L("ui_equal_q"))))),
            conditionalPanel(association,
              panel_card("assoc_diagnostics",
                uiOutput("assoc_checks"),
                conditionalPanel(correlation,
                  div(class = "hl-table-scroll", tableOutput("cor_checks"))))),
            conditionalPanel(regression,
              panel_card("reg_diagnostics",
                div(class = "hl-table-scroll", tableOutput("reg_checks")),
                uiOutput("reg_notes"),
                yes_no("reg_linear", L("ui_reg_linear_q")),
                yes_no("reg_errors", L("ui_reg_errors_q")),
                yes_no("reg_equal_var", L("ui_reg_equal_var_q")),
                conditionalPanel("output.reg_multiple",
                  yes_no("reg_vif", L("ui_reg_vif_q")))),
              panel_card("reg_norm_title",
                div(class = "hl-table-scroll", tableOutput("reg_nrm_table")))),
            panel_card("modern_palette",
              div(class = "hl-figure-controls",
                conditionalPanel(comparison, checkboxInput("curve", L("ui_curve"), TRUE)),
                radioButtons("palette", NULL, inline = TRUE,
                             choiceNames = list(L("modern_color"), L("modern_bw")),
                             choiceValues = c("color", "bw"))),
              conditionalPanel(comparison,
                plotOutput("hist", height = "auto"),
                downloadButton("hist_png", L("modern_hist_png"))),
              conditionalPanel(correlation, plotOutput("cor_preview", height = "360px")),
              conditionalPanel(regression, plotOutput("reg_plot", height = "360px")))),
          wizard_page("result", "page_result", "modern_result_hint",
            div(class = "hl-grid hl-result-grid",
              div(
                panel_card("ui_suggested", uiOutput("suggest_ui"), class = "hl-card-highlight"),
                panel_card("ui_result_table",
                  div(class = "hl-table-scroll", tableOutput("result_table")), uiOutput("result_text")),
                conditionalPanel("output.has_posthoc",
                  panel_card("ui_posthoc", div(class = "hl-table-scroll", tableOutput("posthoc")))),
                conditionalPanel(regression,
                  panel_card("reg_coefficients", div(class = "hl-table-scroll", tableOutput("reg_model"), tableOutput("reg_coef")))),
                conditionalPanel("input.analysis_kind == 'chisq'",
                  panel_card("chi_contingency", div(class = "hl-table-scroll", tableOutput("chi_observed")))),
                conditionalPanel("output.has_chi_posthoc",
                  panel_card("chi_posthoc", div(class = "hl-table-scroll", tableOutput("chi_posthoc"))))),
              div(class = "hl-result-tools",
                panel_card("card_settings",
                  numericInput("alpha", L("ui_alpha"), 0.05, min = 0.001, max = 0.5, step = 0.01),
                  conditionalPanel(paste(comparison, "&& input.design != 'k'"),
                    radioButtons("alternative", L("ui_alternative"),
                                 choiceNames = list(L("alt_two"), L("alt_less"), L("alt_greater")),
                                 choiceValues = c("two.sided", "less", "greater")))),
                panel_card("card_export",
                  div(class = "hl-exports",
                    downloadButton("report_docx", L("modern_word"), class = "btn-primary"),
                    downloadButton("result_png", L("modern_result_png"))),
                  p(class = "hl-muted", L("modern_export_hint"))))),
            panel_card("modern_assumption_summary", uiOutput("assumption_summary")),
            panel_card("modern_distribution", plotOutput("result_plot", height = "360px"))),
          about_page()),
        div(id = "wizard-actions", class = "hl-page-actions",
          actionButton("go_back", L("ui_back"), icon = icon("arrow-left"), disabled = "disabled"),
          actionButton("go_next", L("ui_next"), class = "btn-primary", icon = icon("arrow-right")))))
  )
}

idle <- testcompass:::idle_stopper()
do.call(shinyOptions, testcompass:::bookmark_store())

server <- function(input, output, session) {
  idle$open()
  session$onSessionEnded(idle$close)
  lang <- reactive(input$lang %||% getShinyOption("testcompass.lang", "en"))
  analysis_kind <- reactive(input$analysis_kind %||% "compare")
  restored_inputs <- reactiveVal(NULL)
  observeEvent(TRUE, {
    if (is.null(shiny::getQueryString(session)[["_state_id_"]])) {
      showModal(modalDialog(
        div(class = "hl-welcome", app_mark(76), h2(tr("app_title", lang())),
          p(tr("welcome_language", "tr"), "/", tr("welcome_language", "en")),
          div(class = "hl-welcome-actions",
            actionButton("start_tr", "Türkçe", class = "btn-primary"),
            actionButton("start_en", "English"))),
        footer = NULL, easyClose = FALSE, size = "s"))
    }
  }, once = TRUE)
  observeEvent(input$start_tr, { updateSelectInput(session, "lang", selected = "tr"); removeModal() })
  observeEvent(input$start_en, { updateSelectInput(session, "lang", selected = "en"); removeModal() })
  observeEvent(input$theme, session$sendCustomMessage("hl-theme", input$theme))
  observeEvent(lang(), {
    l <- lang()
    updateSelectInput(session, "theme", choices = theme_choices(l), selected = isolate(input$theme) %||% "light")
    session$sendCustomMessage("hl-language", list(
      code = l, browse = tr("file_browse", l), placeholder = tr("file_placeholder", l)))
  })
  setBookmarkExclude(c("browser", "start_tr", "start_en", "go_next", "go_back", "go_step",
                       "go_about", "go_analysis", "demo"))
  observeEvent(input$browser, session$doBookmark())
  onBookmark(function(state) {
    state$values$step <- step()
    state$values$demo <- demo()
    state$values$about <- about_open()
  })
  onRestored(function(state) {
    restored_inputs(state$input)
    demo(isTRUE(state$values$demo))
    step(state$values$step %||% 1L)
    about_open(isTRUE(state$values$about))
  })
  onBookmarked(function(url) {
    showModal(modalDialog(title = tr("modern_browser", lang()),
      p(tr("modern_transfer", lang())),
      tags$a(href = url, target = "_blank", rel = "noopener", class = "btn btn-primary",
             tr("modern_browser", lang())), easyClose = TRUE))
  })
  for (i in seq_along(label_keys)) local({
    key <- label_keys[i]; id <- paste0("lbl", i)
    output[[id]] <- renderText(tr(key, lang()))
    # labels in hidden wizard tabs must be ready the moment the tab shows
    outputOptions(output, id, suspendWhenHidden = FALSE)
  })
  # Show a core error (already translated) to the student instead of crashing.
  safe <- function(expr) tryCatch(expr, error = function(e) {
    if (inherits(e, "shiny.silent.error")) stop(e)
    validate(need(FALSE, conditionMessage(e)))
  })
  yes <- function(id) identical(input[[id]], "yes")
  independence_error <- reactive({
    tr(if (analysis_kind() == "cor") "ui_cor_indep_stop" else "stop_not_independent", lang())
  })
  independence_note <- reactive({
    tr(if (analysis_kind() == "cor") "cor_independent_rows" else "modern_independent", lang())
  })
  output$independence_question <- renderText({
    tr(switch(analysis_kind(), cor = "ui_cor_indep_q", reg = "ui_reg_indep_q", "ui_indep_q"), lang())
  })
  output$independence_warning <- renderText(independence_error())
  output$about_reference <- renderText({
    tr("about_reference", lang(), as.character(utils::packageVersion("testcompass")))
  })

  # ---- Step 1: data ----
  demo <- reactiveVal(FALSE)
  observeEvent(input$demo, demo(TRUE))
  observeEvent(input$file, demo(FALSE))
  output$ext <- reactive(if (demo()) "" else tolower(tools::file_ext(input$file$name %||% "")))
  outputOptions(output, "ext", suspendWhenHidden = FALSE)
  dat <- reactive({
    if (demo()) return(datasets::PlantGrowth)
    req(input$file)
    auto <- function(v) if (identical(v %||% "auto", "auto")) NULL else v
    safe(read_data(input$file$datapath, sheet = input$sheet %||% 1,
                   sep = auto(input$sep), dec = auto(input$dec), lang = lang()))
  })
  output$data_status <- renderUI({
    d <- tryCatch(dat(), error = function(e) NULL)
    if (is.null(d)) {
      span(class = "hl-status-pill", icon("database"), tr("data_waiting", lang()))
    } else {
      source <- if (demo()) "PlantGrowth" else input$file$name
      span(class = "hl-status-pill ready", icon("circle-check"), source)
    }
  })
  output$preview_meta <- renderUI({
    l <- lang()
    if (is.null(input$file) && !demo()) {
      return(div(class = "hl-empty", span(class = "hl-tile-icon", icon("table")),
                 strong(tr("data_empty_title", l)), p(tr("data_empty_hint", l))))
    }
    d <- dat()
    stats <- c(nrow(d), ncol(d), sum(is.na(d)))
    labels <- c("data_rows", "data_columns", "data_missing")
    tags$dl(class = "hl-data-metrics", lapply(seq_along(stats), function(i)
      div(tags$dt(tr(labels[i], l)), tags$dd(fmt_num(stats[i], digits = 0, lang = l)))))
  })
  output$preview <- renderTable(utils::head(dat(), 10), width = "100%")
  saved_choice <- function(id, choices) {
    saved <- isolate(restored_inputs())
    saved_value <- if (is.null(saved)) NULL else saved[[id]]
    intersect(isolate(input[[id]]) %||% saved_value, choices)
  }
  observeEvent(list(dat(), restored_inputs()), {
    d <- dat()
    num <- names(d)[vapply(d, is.numeric, logical(1))]
    updateSelectInput(session, "y", choices = num, selected = saved_choice("y", num))
    updateSelectInput(session, "group", choices = names(d), selected = saved_choice("group", names(d)))
    updateSelectInput(session, "measures", choices = num, selected = saved_choice("measures", num))
    updateSelectInput(session, "reg_y", choices = num, selected = saved_choice("reg_y", num))
    updateSelectInput(session, "reg_x", choices = num, selected = saved_choice("reg_x", num))
  })
  observeEvent(list(dat(), analysis_kind(), lang(), restored_inputs()), {
    req(analysis_kind() %in% c("chisq", "cor"))
    d <- dat()
    valid_type <- if (analysis_kind() == "cor") function(x) is.numeric(x) || is.ordered(x) else
      function(x) is.factor(x) || is.character(x) || is.logical(x) || is.numeric(x)
    columns <- names(d)[vapply(d, valid_type, logical(1))]
    choices <- c(stats::setNames("", tr("assoc_choose", lang())), columns)
    for (id in c("assoc_x", "assoc_y")) {
      selected <- saved_choice(id, columns)
      updateSelectInput(session, id, choices = choices, selected = if (length(selected)) selected else "")
    }
  })

  relation_inputs <- reactive({
    req(analysis_kind() %in% c("chisq", "cor"))
    d <- dat()
    labels <- c(input$assoc_x, input$assoc_y)
    validate(need(length(labels) == 2L && all(labels %in% names(d)) && length(unique(labels)) == 2L,
                  tr("assoc_distinct", lang())))
    list(x = d[[labels[1]]], y = d[[labels[2]]], variable_labels = labels)
  })
  relation_fit <- reactive({
    validate(need(yes("indep"), independence_error()))
    p <- relation_inputs()
    if (analysis_kind() == "chisq") {
      safe(run_chisq(p$x, p$y, alpha(), lang()))
    } else {
      safe(run_correlation(p$x, p$y, input$corr_method %||% "auto", alpha(), lang()))
    }
  })
  relation_tables <- reactive({
    testcompass:::association_tables(relation_fit(), relation_inputs()$variable_labels, lang())
  })
  output$assoc_checks <- renderUI(tags$ul(lapply(c(independence_note(),
                                                  relation_fit()$association$diagnostics), tags$li)))
  output$cor_checks <- renderTable(relation_tables()$cor_diagnostics)
  output$chi_observed <- renderTable(relation_tables()$chi_contingency)
  output$chi_posthoc <- renderTable(relation_tables()$chi_posthoc)
  output$has_chi_posthoc <- reactive({
    analysis_kind() == "chisq" && tryCatch(!is.null(relation_fit()$posthoc), error = function(e) FALSE)
  })
  outputOptions(output, "has_chi_posthoc", suspendWhenHidden = FALSE)

  draw_relation <- function() {
    testcompass:::draw_association_plot(relation_fit(), relation_inputs()$variable_labels,
                                      input$palette %||% "color", lang())
  }
  output$cor_preview <- renderPlot(draw_relation())

  # ---- Regression: inputs, diagnostics, decisions ----
  reg_inputs <- reactive({
    req(analysis_kind() == "reg")
    d <- dat()
    validate(need(input$reg_y %in% names(d) && length(input$reg_x) >= 1L &&
                    all(input$reg_x %in% names(d)) && !(input$reg_y %in% input$reg_x),
                  tr("reg_need_vars", lang())))
    list(y = d[[input$reg_y]], x = d[input$reg_x], variable_labels = c(input$reg_y, input$reg_x))
  })
  reg_check <- reactive({
    i <- reg_inputs()
    safe(check_regression(i$y, i$x, alpha(), lang()))
  })
  reg_fit <- reactive({
    validate(need(yes("indep"), independence_error()))
    i <- reg_inputs()
    r <- safe(run_regression(i$y, i$x, independent_obs = yes("indep"), linear = yes("reg_linear"),
                             independent_errors = yes("reg_errors"), equal_var = yes("reg_equal_var"),
                             no_multicollinearity = if (ncol(i$x) > 1L) yes("reg_vif") else NULL,
                             alpha = alpha(), lang = lang()))
    validate(need(r$test != "none", paste(r$reasons, collapse = " ")))
    r
  })
  reg_tables <- reactive(testcompass:::regression_tables(reg_check(), lang = lang()))
  output$reg_checks <- renderTable(reg_tables()$diagnostics)
  output$reg_notes <- renderUI({
    tagList(h5(tr("ui_notes", lang())), tags$ul(lapply(reg_check()$notes, tags$li)))
  })
  output$reg_nrm_table <- renderTable(normality_table(reg_check()$normality, lang()))
  output$reg_model <- renderTable(testcompass:::regression_tables(reg_check(), reg_fit(), lang())$model)
  output$reg_coef <- renderTable(testcompass:::regression_tables(reg_check(), reg_fit(), lang())$coefficients)
  output$reg_plot <- renderPlot(testcompass:::draw_regression_plot(reg_check(), input$palette %||% "color", lang()))
  output$reg_multiple <- reactive(tryCatch(reg_check()$multiple, error = function(e) FALSE))
  outputOptions(output, "reg_multiple", suspendWhenHidden = FALSE)
  # Preselect each radio only when its suggestion changes, so a language switch keeps the student's choice.
  last_reg <- reactiveVal(list())
  observeEvent(reg_check(), {
    ch <- reg_check()
    sug <- list(reg_linear = ch$reset$suggested, reg_errors = ch$dw$suggested,
                reg_equal_var = ch$bp$suggested, reg_vif = ch$vif_suggested)
    for (id in names(sug)) {
      if (!is.null(sug[[id]]) && !identical(sug[[id]], last_reg()[[id]]))
        updateRadioButtons(session, id, selected = if (sug[[id]]) "yes" else "no")
    }
    last_reg(sug)
  })

  # ---- Step 2: design -> data prep (no statistics) ----
  prep <- reactive({
    d <- dat(); l <- lang(); des <- req(input$design)
    paired <- des != "one" && yes("paired")
    if (!paired) {
      validate(need(input$y %in% names(d) && (des == "one" || input$group %in% names(d)),
                    tr("ui_need_vars", l)))
      y <- d[[input$y]]
      group <- if (des == "one") NULL else d[[input$group]]
      p <- list(y = y, group = group, nx = y, ngroup = group)
    } else {
      ms <- input$measures
      validate(need(all(ms %in% names(d)), tr("ui_need_vars", l)))
      if (des == "two") validate(need(length(ms) == 2, tr("ui_need_two_cols", l)))
      else validate(need(length(ms) >= 3, tr("ui_need_k_cols", l)))
      m <- d[ms]
      m <- m[rowSums(is.finite(as.matrix(m))) == ncol(m), , drop = FALSE]  # same rows the tests use
      p <- if (des == "two") list(measures = d[ms], nx = m[[1]] - m[[2]]) else
        list(measures = d[ms], nx = unlist(m, use.names = FALSE),
             ngroup = factor(rep(ms, each = nrow(m)), levels = ms))
    }
    # check_normality errors untranslated on empty input, so guard here
    validate(need(is.numeric(p$nx) && sum(is.finite(p$nx)) >= 3, tr("ui_need_values", l)))
    c(p, design = des, paired = paired,
      list(variable_labels = if (paired) input$measures else c(input$y, if (des != "one") input$group)))
  })

  # ---- Step 3: assumptions ----
  normality <- reactive({
    p <- prep()
    safe(check_normality(p$nx, p$ngroup, lang = lang()))
  })
  normality_table <- function(nr, l) {
    t <- nr$table
    pf <- function(v) vapply(v, function(x) sub("^= ", "", fmt_p(x, l)), "")
    data.frame(check.names = FALSE,
               setNames(list(t$group), tr("col_group", l)), n = t$n,
               setNames(list(fmt_num(t$skewness, 2, l)), tr("col_skewness", l)),
               setNames(list(fmt_num(t$kurtosis, 2, l)), tr("col_kurtosis", l)),
               "Shapiro-Wilk p" = pf(t$sw_p), "Kolmogorov-Smirnov p" = pf(t$ks_p),
               "Lilliefors p" = pf(t$lillie_p),
               setNames(list(ifelse(t$normal, tr("ui_yes", l), tr("ui_no", l))), tr("col_normal", l)))
  }
  output$nrm_table <- renderTable(normality_table(normality(), lang()))
  output$nrm_notes <- renderUI({
    nr <- normality(); l <- lang()
    tagList(h5(tr("ui_notes", l)), tags$ul(lapply(nr$notes, tags$li)),
            tags$p(tags$strong(tr(if (nr$all_normal) "nrm_all_normal" else "nrm_not_all_normal", l))))
  })
  # Up to 2 panels per row, 300 px per row.
  hist_groups <- reactive({ g <- prep()$ngroup; if (is.null(g)) 1L else nlevels(factor(g)) })
  output$hist <- renderPlot({
    testcompass:::draw_analysis_plot(prep(), "hist", input$palette %||% "color", isTRUE(input$curve), lang())
  }, height = function() 300 * ceiling(tryCatch(hist_groups(), error = function(e) 1L) / 2))
  show_levene <- reactive({
    if (analysis_kind() != "compare") return(FALSE)
    p <- prep()
    p$design != "one" && !p$paired && isTRUE(normality()$all_normal)
  })
  output$show_levene <- reactive(tryCatch(show_levene(), error = function(e) FALSE))
  outputOptions(output, "show_levene", suspendWhenHidden = FALSE)
  alpha <- reactive({
    a <- input$alpha %||% 0.05
    validate(need(is.finite(a) && a > 0 && a < 1, tr("ui_need_numbers", lang())))
    a
  })
  levene <- reactive({
    req(show_levene()); p <- prep()
    safe(check_variance(p$y, p$group, alpha = alpha(), lang = lang()))
  })
  # Preselect only when the suggestion changes, so a language switch keeps the student's choice.
  last_suggested <- reactiveVal(NULL)
  observeEvent(levene(), {
    eq <- levene()$equal_suggested
    if (!identical(eq, last_suggested())) {
      last_suggested(eq)
      updateRadioButtons(session, "equal", selected = if (eq) "yes" else "no")
    }
  })
  output$levene <- renderText({
    v <- levene(); l <- lang()
    paste(tr("lev_result", l, fmt_num(v$df1, 0, l), fmt_num(v$df2, 0, l),
             fmt_num(v$F, 2, l), fmt_p(v$p, l)), v$note)
  })

  # ---- Step 4: suggestion and result ----
  suggestion <- reactive({
    p <- prep(); req(input$indep)
    eq <- if (show_levene()) yes("equal") else NULL
    safe(suggest_test(p$design, independent_obs = yes("indep"), paired = p$paired,
                      normality = normality(), equal_var = eq, lang = lang()))
  })
  result <- reactive({
    if (analysis_kind() == "reg") return(reg_fit())
    if (analysis_kind() != "compare") return(relation_fit())
    s <- suggestion(); p <- prep()
    validate(need(s$test != "none", tr("stop_not_independent", lang())))
    mu <- input$mu %||% 0
    validate(need(is.finite(mu), tr("ui_need_numbers", lang())))
    alt <- if (p$design == "k") "two.sided" else input$alternative %||% "two.sided"
    safe(run_test(s$test, y = p$y, group = p$group, measures = p$measures,
                  mu = mu, alpha = alpha(), alternative = alt, lang = lang()))
  })
  output$suggest_ui <- renderUI({
    if (analysis_kind() == "reg") {
      return(tagList(h3(class = "hl-test-name", reg_fit()$test),
                     tags$ul(lapply(reg_check()$notes, tags$li))))
    }
    if (analysis_kind() != "compare") {
      r <- relation_fit()
      return(tagList(h3(class = "hl-test-name", r$test),
                     tags$ul(lapply(r$association$diagnostics, tags$li))))
    }
    s <- suggestion(); l <- lang(); n <- length(s$reasons)
    tagList(h3(class = "hl-test-name", tr(paste0("test_", s$test), l)),
            div(class = if (isTRUE(s$parametric)) "alert alert-success" else "alert alert-warning",
                tags$strong(s$reasons[n])),
            h5(tr("ui_why", l)), tags$ul(lapply(s$reasons[-n], tags$li)))
  })
  output$result_table <- renderTable({
    r <- result(); l <- lang()
    out <- list(r$test, paste(names(r$statistic), "=", fmt_num(r$statistic, 2, l)),
                paste(testcompass:::fmt_df(r$df, l), collapse = ", "),
                fmt_p(r$p, l), paste(r$effect$name, "=", fmt_num(r$effect$value, 2, l)),
                tr(r$effect$magnitude_key, l))
    names(out) <- c(tr("lbl_test", l), tr("lbl_statistic", l), tr("lbl_df", l), "p",
                    tr("lbl_effect", l), tr("ui_magnitude", l))
    as.data.frame(out, check.names = FALSE)
  })
  # rstatix post-hoc tables differ by test; all have group1, group2, p.adj and
  # either estimate (Tukey, Games-Howell) or statistic (Dunn, pairwise t/Wilcoxon).
  posthoc_table <- reactive({
    ph <- result()$posthoc; l <- lang()
    if (is.null(ph)) return(NULL)
    est <- if ("estimate" %in% names(ph)) "estimate" else "statistic"
    out <- list(ph$group1, ph$group2, fmt_num(ph[[est]], 2, l),
                vapply(ph$p.adj, function(x) sub("^= ", "", fmt_p(x, l)), ""))
    names(out) <- c(tr("col_group1", l), tr("col_group2", l),
                    tr(if (est == "estimate") "col_difference" else "lbl_statistic", l),
                    tr("col_p_adj", l))
    as.data.frame(out, check.names = FALSE)
  })
  output$posthoc <- renderTable(posthoc_table())
  has_posthoc <- reactive({
    analysis_kind() == "compare" && tryCatch(!is.null(result()$posthoc), error = function(e) FALSE)
  })
  output$has_posthoc <- has_posthoc
  outputOptions(output, "has_posthoc", suspendWhenHidden = FALSE)
  output$result_text <- renderUI({
    r <- result(); l <- lang()
    tagList(
      if (length(r$notes)) tags$ul(lapply(r$notes, tags$li)),
      if (r$n_dropped > 0) tags$p(tr("lbl_dropped", l), ": ", r$n_dropped),
      h4(tr("ui_apa", l)), tags$blockquote(r$apa),
      h4(tr("ui_meaning", l)), tags$p(r$explanation))
  })

  # ---- Navigation ----
  step <- reactiveVal(1)
  about_open <- reactiveVal(FALSE)
  observe({
    updateTabsetPanel(session, "wizard", selected = if (about_open()) "about" else steps[step()])
    session$sendCustomMessage("hl-step", list(step = step(), about = about_open()))
  })
  observeEvent(input$go_about, {
    removeNotification("wizard-validation")
    about_open(TRUE)
  })
  observeEvent(input$go_analysis, about_open(FALSE))
  step_error <- function(index) {
    l <- lang()
    switch(index,
      if (is.null(input$file) && !demo()) tr("ui_need_file", l) else
        tryCatch({ dat(); NULL }, error = conditionMessage),
      if (!yes("indep")) independence_error() else
        tryCatch({
          switch(analysis_kind(), compare = prep(), reg = reg_check(), relation_fit())
          NULL
        },
                 error = conditionMessage),
      tryCatch({
        if (analysis_kind() == "compare") {
          normality()
          if (show_levene()) levene()
        } else if (analysis_kind() == "reg") {
          reg_fit()
        } else {
          relation_fit()
        }
        NULL
      }, error = conditionMessage), NULL)
  }
  navigate <- function(target) {
    current <- step()
    about_open(FALSE)
    removeNotification("wizard-validation")
    if (target > current) {
      for (index in seq.int(current, target - 1L)) {
        err <- step_error(index)
        if (!is.null(err)) {
          step(index)
          showNotification(err, type = "error", id = "wizard-validation")
          return(invisible(NULL))
        }
      }
    }
    step(target)
  }
  observeEvent(input$go_step, {
    target <- match(input$go_step, seq_along(steps))
    req(!is.na(target))
    navigate(target)
  })
  observeEvent(input$go_back, navigate(max(1, step() - 1)))
  observeEvent(input$go_next, navigate(min(length(steps), step() + 1)))

  assumption_text <- reactive({
    l <- lang()
    if (analysis_kind() == "reg") {
      return(c(independence_note(), reg_check()$notes, result()$notes))
    }
    if (analysis_kind() != "compare") {
      r <- relation_fit()
      return(c(independence_note(), paste(tr("lbl_dropped", l), r$n_dropped)))
    }
    p <- prep()
    c(tr("modern_independent", l), normality()$notes,
      if (show_levene()) c(levene()$note,
        tr("modern_variance_choice", l, tr(if (yes("equal")) "ui_yes" else "ui_no", l))),
      result()$notes, paste(tr("lbl_dropped", l), result()$n_dropped))
  })
  output$assumption_summary <- renderUI(tags$ul(lapply(assumption_text(), tags$li)))
  output$result_plot <- renderPlot({
    if (analysis_kind() == "reg") {
      reg_fit()
      testcompass:::draw_regression_plot(reg_check(), input$palette %||% "color", lang())
    } else if (analysis_kind() != "compare") draw_relation() else {
      result()
      testcompass:::draw_analysis_plot(prep(), "result", input$palette %||% "color", lang = lang())
    }
  })
  output$hist_png <- downloadHandler(filename = function() paste0("testcompass-histogram-", input$palette %||% "color", ".png"),
    content = function(file) testcompass:::write_analysis_png(file, prep(), "hist", input$palette %||% "color", isTRUE(input$curve), lang()))
  output$result_png <- downloadHandler(filename = function() paste0("testcompass-result-", input$palette %||% "color", ".png"),
    content = function(file) {
      r <- result()
      palette <- input$palette %||% "color"
      if (analysis_kind() == "reg") {
        testcompass:::write_regression_png(file, reg_check(), palette, lang())
      } else if (analysis_kind() != "compare") {
        testcompass:::write_association_png(file, r, relation_inputs()$variable_labels, palette, lang())
      } else {
        testcompass:::write_analysis_png(file, prep(), "result", palette, lang = lang())
      }
    })
  output$report_docx <- downloadHandler(filename = function() paste0("testcompass-", Sys.Date(), ".docx"),
    content = function(file) {
      r <- result()
      source <- if (demo()) "PlantGrowth" else input$file$name
      palette <- input$palette %||% "color"
      if (analysis_kind() == "reg") {
        testcompass:::write_analysis_report(file, r, prep = list(variable_labels = c(input$reg_y, input$reg_x)),
                                           alpha = alpha(), source_name = source, lang = lang(), palette = palette)
      } else if (analysis_kind() != "compare") {
        testcompass:::write_analysis_report(file, r, prep = relation_inputs(), alpha = alpha(),
                                           source_name = source, lang = lang(), palette = palette)
      } else {
        p <- prep()
        testcompass:::write_analysis_report(file, r, normality(), suggestion(), p,
          levene = if (show_levene()) levene() else NULL, equal_var = yes("equal"),
          alpha = alpha(), alternative = if (p$design == "k") "two.sided" else input$alternative %||% "two.sided",
          mu = input$mu %||% 0, source_name = source, lang = lang(),
          palette = palette, curve = isTRUE(input$curve))
      }
    })
}

shinyApp(ui, server, enableBookmarking = "server")
