args <- commandArgs(trailingOnly = TRUE)
port <- as.integer(args[1])
shiny::runApp(".", host = "127.0.0.1", port = port, launch.browser = FALSE)
