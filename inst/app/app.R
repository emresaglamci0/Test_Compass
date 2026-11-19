# testcompass wizard. Thin layer: collects input and calls core functions only.
library(shiny)
library(testcompass)

# Every label is a textOutput filled by tr(), so switching language never rebuilds inputs.
label_keys <- character()
L <- function(key) {
  label_keys <<- c(label_keys, key)
  textOutput(paste0("lbl", length(label_keys)), inline = TRUE)
}
steps <- c("data", "design", "assume", "result")
yes_no <- function(id, q) radioButtons(id, L(q), choiceNames = list(L("ui_yes"), L("ui_no")),
                                       choiceValues = c("yes", "no"), inline = TRUE)

ui <- fluidPage(
  fluidRow(
    column(9, h2(L("app_title"))),
    column(3, selectInput("lang", L("ui_language"),
                          c(English = "en", "Türkçe" = "tr"),
                          selected = getShinyOption("testcompass.lang", "en")))
  ),
  tabsetPanel(
    id = "wizard", type = "hidden",
    tabPanelBody("data",
      h3(L("step_data")),
      fileInput("file", L("ui_file"), accept = c(".xlsx", ".xls", ".csv", ".sav", ".dat")),
      conditionalPanel("output.ext == 'xlsx' || output.ext == 'xls'",
                       numericInput("sheet", L("ui_sheet"), 1, min = 1, step = 1)),
      conditionalPanel("output.ext == 'csv' || output.ext == 'dat'",
        radioButtons("sep", L("ui_sep"), inline = TRUE,
                     choiceNames = list(L("ui_sep_auto"), ",", ";", L("ui_sep_tab")),
                     choiceValues = c("auto", ",", ";", "\t")),
        radioButtons("dec", L("ui_dec"), inline = TRUE,
                     choiceNames = list(L("ui_sep_auto"), ".", ","),
                     choiceValues = c("auto", ".", ","))),
      h4(L("ui_preview")),
      tableOutput("preview")
    ),
    tabPanelBody("design",
      h3(L("step_design")),
      radioButtons("design", L("ui_design"),
                   choiceNames = list(L("design_one"), L("design_two"), L("design_k")),
                   choiceValues = c("one", "two", "k")),
      yes_no("indep", "ui_indep_q"),
      helpText(L("ui_indep_help")),
      conditionalPanel("input.indep == 'no'",
                       div(class = "alert alert-danger", L("stop_not_independent"))),
      conditionalPanel("input.indep == 'yes'",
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
                         selectInput("measures", L("ui_measures"), NULL, multiple = TRUE)))
    ),
    tabPanelBody("assume",
      h3(L("step_assume")),
      h4(L("nrm_title")),
      tableOutput("nrm_table"),
      uiOutput("nrm_notes"),
      checkboxInput("curve", L("ui_curve"), TRUE),
      plotOutput("hist", height = "auto"),
      conditionalPanel("output.show_levene",
        h4(L("ui_levene_title")),
        textOutput("levene"),
        yes_no("equal", "ui_equal_q"))
    ),
    tabPanelBody("result",
      h3(L("step_result")),
      numericInput("alpha", L("ui_alpha"), 0.05, min = 0.001, max = 0.5, step = 0.01),
      conditionalPanel("input.design != 'k'",
        radioButtons("alternative", L("ui_alternative"), inline = TRUE,
                     choiceNames = list(L("alt_two"), L("alt_less"), L("alt_greater")),
                     choiceValues = c("two.sided", "less", "greater"))),
      uiOutput("suggest_ui"),
      h4(L("ui_result_table")),
      tableOutput("result_table"),
      conditionalPanel("output.has_posthoc", h4(L("ui_posthoc")), tableOutput("posthoc")),
      uiOutput("result_text")
    )
  ),
  hr(),
  actionButton("go_back", L("ui_back")),
  actionButton("go_next", L("ui_next"), class = "btn-primary")
)

server <- function(input, output, session) {
  lang <- reactive(input$lang %||% getShinyOption("testcompass.lang", "en"))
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

  # ---- Step 1: data ----
  output$ext <- reactive(tolower(tools::file_ext(input$file$name %||% "")))
  outputOptions(output, "ext", suspendWhenHidden = FALSE)
  dat <- reactive({
    req(input$file)
    auto <- function(v) if (identical(v %||% "auto", "auto")) NULL else v
    safe(read_data(input$file$datapath, sheet = input$sheet %||% 1,
                   sep = auto(input$sep), dec = auto(input$dec), lang = lang()))
  })
  output$preview <- renderTable(utils::head(dat(), 10))
  observeEvent(dat(), {
    d <- dat()
    num <- names(d)[vapply(d, is.numeric, logical(1))]
    keep <- function(id, ch) intersect(isolate(input[[id]]), ch)
    updateSelectInput(session, "y", choices = num, selected = keep("y", num))
    updateSelectInput(session, "group", choices = names(d), selected = keep("group", names(d)))
    updateSelectInput(session, "measures", choices = num, selected = keep("measures", num))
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
      p <- if (des == "two") list(measures = m, nx = m[[1]] - m[[2]]) else
        list(measures = m, nx = unlist(m, use.names = FALSE),
             ngroup = factor(rep(ms, each = nrow(m)), levels = ms))
    }
    # check_normality errors untranslated on empty input, so guard here
    validate(need(is.numeric(p$nx) && sum(is.finite(p$nx)) >= 3, tr("ui_need_values", l)))
    c(p, design = des, paired = paired)
  })

  # ---- Step 3: assumptions ----
  normality <- reactive({
    p <- prep()
    safe(check_normality(p$nx, p$ngroup, lang = lang()))
  })
  output$nrm_table <- renderTable({
    nr <- normality(); l <- lang(); t <- nr$table
    pf <- function(v) vapply(v, function(x) sub("^= ", "", fmt_p(x, l)), "")
    data.frame(check.names = FALSE,
               setNames(list(t$group), tr("col_group", l)), n = t$n,
               setNames(list(fmt_num(t$skewness, 2, l)), tr("col_skewness", l)),
               setNames(list(fmt_num(t$kurtosis, 2, l)), tr("col_kurtosis", l)),
               "Shapiro-Wilk p" = pf(t$sw_p), "Kolmogorov-Smirnov p" = pf(t$ks_p),
               "Lilliefors p" = pf(t$lillie_p),
               setNames(list(ifelse(t$normal, tr("ui_yes", l), tr("ui_no", l))), tr("col_normal", l)))
  })
  output$nrm_notes <- renderUI({
    nr <- normality(); l <- lang()
    tagList(h5(tr("ui_notes", l)), tags$ul(lapply(nr$notes, tags$li)),
            tags$p(tags$strong(tr(if (nr$all_normal) "nrm_all_normal" else "nrm_not_all_normal", l))))
  })
  # Up to 2 panels per row, 300 px per row.
  hist_groups <- reactive({ g <- prep()$ngroup; if (is.null(g)) 1L else nlevels(factor(g)) })
  output$hist <- renderPlot({
    p <- prep(); l <- lang(); curve <- isTRUE(input$curve)
    if (is.null(p$ngroup)) return(plot_histogram(p$nx, curve, lang = l))
    g <- factor(p$ngroup); k <- nlevels(g)
    graphics::par(mfrow = c(ceiling(k / 2), min(k, 2)))
    for (lv in levels(g)) plot_histogram(p$nx[g == lv], curve, main = lv, lang = l)
  }, height = function() 300 * ceiling(tryCatch(hist_groups(), error = function(e) 1L) / 2))
  show_levene <- reactive({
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
    s <- suggestion(); p <- prep()
    validate(need(s$test != "none", tr("stop_not_independent", lang())))
    mu <- input$mu %||% 0
    validate(need(is.finite(mu), tr("ui_need_numbers", lang())))
    alt <- if (p$design == "k") "two.sided" else input$alternative %||% "two.sided"
    safe(run_test(s$test, y = p$y, group = p$group, measures = p$measures,
                  mu = mu, alpha = alpha(), alternative = alt, lang = lang()))
  })
  output$suggest_ui <- renderUI({
    s <- suggestion(); l <- lang(); n <- length(s$reasons)
    tagList(h4(paste0(tr("ui_suggested", l), ": ", tr(paste0("test_", s$test), l))),
            div(class = if (isTRUE(s$parametric)) "alert alert-success" else "alert alert-warning",
                tags$strong(s$reasons[n])),
            h5(tr("ui_why", l)), tags$ul(lapply(s$reasons[-n], tags$li)))
  })
  output$result_table <- renderTable({
    r <- result(); l <- lang(); df <- r$df
    out <- list(r$test, paste(names(r$statistic), "=", fmt_num(r$statistic, 2, l)),
                if (is.null(df)) "" else paste(fmt_num(df, if (all(df == round(df))) 0 else 2, l), collapse = ", "),
                fmt_p(r$p, l), paste(r$effect$name, "=", fmt_num(r$effect$value, 2, l)),
                tr(r$effect$magnitude_key, l))
    names(out) <- c(tr("lbl_test", l), tr("lbl_statistic", l), "df", "p",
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
  has_posthoc <- reactive(tryCatch(!is.null(result()$posthoc), error = function(e) FALSE))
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
  observeEvent(step(), updateTabsetPanel(session, "wizard", selected = steps[step()]))
  observeEvent(input$go_back, step(max(1, step() - 1)))
  observeEvent(input$go_next, {
    l <- lang()
    err <- switch(step(),
      if (is.null(input$file)) tr("ui_need_file", l) else
        tryCatch({ dat(); NULL }, error = conditionMessage),
      if (!yes("indep")) tr("stop_not_independent", l) else
        tryCatch({ prep(); NULL }, error = conditionMessage),
      NULL, NULL)
    if (!is.null(err)) showNotification(err, type = "error")
    else step(min(length(steps), step() + 1))
  })
}

shinyApp(ui, server)
