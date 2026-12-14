fake <- function() {
  e <- new.env(); e$jobs <- list(); e$stops <- 0
  e$schedule <- function(f, delay) { e$jobs[[length(e$jobs) + 1]] <- list(f = f, delay = delay) }
  e$stop <- function() e$stops <- e$stops + 1
  e
}
test_that("last session closing stops the app after the grace period", {
  e <- fake(); s <- idle_stopper(grace = 10, stop = e$stop, schedule = e$schedule)
  s$open(); s$close()
  expect_equal(e$jobs[[1]]$delay, 10)
  e$jobs[[1]]$f(); expect_equal(e$stops, 1)
})
test_that("a session opened within the grace period keeps the app alive (reload, open in browser)", {
  e <- fake(); s <- idle_stopper(stop = e$stop, schedule = e$schedule)
  s$open(); s$close(); s$open()
  e$jobs[[1]]$f(); expect_equal(e$stops, 0)
})
test_that("closing one of two sessions does not stop the app", {
  e <- fake(); s <- idle_stopper(stop = e$stop, schedule = e$schedule)
  s$open(); s$open(); s$close()
  for (j in e$jobs) j$f(); expect_equal(e$stops, 0)
})
test_that("stopper only stops a running app", {
  s <- idle_stopper(schedule = function(f, delay) f())
  expect_silent({ s$open(); s$close() })
})
test_that("bookmarks are stored under the given temp folder, never in the app folder", {
  root <- withr::local_tempdir()
  b <- bookmark_store(root)
  b$save.interface("abc", function(dir) writeLines("state", file.path(dir, "input.rds")))
  expect_true(file.exists(file.path(root, "shiny_bookmarks", "abc", "input.rds")))
  seen <- NULL
  b$load.interface("abc", function(dir) seen <<- dir)
  expect_equal(normalizePath(seen), normalizePath(file.path(root, "shiny_bookmarks", "abc")))
  expect_error(b$load.interface("missing", function(dir) NULL), "not found")
})
