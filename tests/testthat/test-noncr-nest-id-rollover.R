inspector_rule_for_test <- function(table, marker) {
  path <- app_file(
    "ai", "codex_proposals", "validator_sandbox",
    "inspector_lists_by_table", paste0(table, "_hard.R")
  )
  rules <- as.list(parse(file = path)[[1L]])[-1L]
  found <- vapply(rules, function(rule) {
    grepl(marker, paste(deparse(rule), collapse = "\n"), fixed = TRUE)
  }, logical(1))
  testthat::expect_equal(sum(found), 1L)
  rules[[which(found)]]
}

run_inspector_rule_for_test <- function(rule, rows, existing = NULL) {
  env <- new.env(parent = globalenv())
  env$x <- data.table::as.data.table(rows)
  env$try_validator <- function(expr, nam = NULL) force(expr)
  env$db_get <- function(query, ...) {
    testthat::expect_match(query, "FROM NESTS", fixed = TRUE)
    existing
  }
  eval(rule, envir = env)
}

test_that("a non-CR BADO three-digit tally remains intact across entry tables", {
  nest_format <- inspector_rule_for_test("NESTS", "noncr_bado_pat <-")
  nest_tally <- inspector_rule_for_test("NESTS", "NEST_014 discovery tally")
  egg_format <- inspector_rule_for_test("EGGS", "EGG_004 nest id")
  capture_format <- inspector_rule_for_test("CAPTURES", "CAP_009 nest id")
  resighting_format <- inspector_rule_for_test("RESIGHTINGS", "RES_004C nest id")

  nest <- data.frame(
    nest_id = "BA33112", site = "KT", species = "BADO",
    nest_state = "S", date = "2026-11-29", time_visit = "09:00"
  )
  history <- data.frame(nest_id = "BA3399", nest_state = "S")
  expect_equal(nrow(run_inspector_rule_for_test(nest_format, nest)), 0L)
  expect_equal(nrow(run_inspector_rule_for_test(nest_tally, nest, history)), 0L)
  shorter <- nest
  shorter$nest_id <- "BA3312"
  expect_equal(nrow(run_inspector_rule_for_test(nest_format, shorter)), 0L)
  expect_equal(nrow(run_inspector_rule_for_test(
    egg_format, data.frame(nest_id = "BA33112")
  )), 0L)
  expect_equal(nrow(run_inspector_rule_for_test(
    capture_format, data.frame(nest_id = "BA33112", site = "KT")
  )), 0L)
  expect_equal(nrow(run_inspector_rule_for_test(
    resighting_format, data.frame(nest_id = "BA33112", site = "KT", species = "BADO")
  )), 0L)
  expect_equal(nrow(run_inspector_rule_for_test(
    resighting_format, data.frame(nest_id = "BA3312", site = "KT", species = "BADO")
  )), 0L)

  # A negative seven-digit suffix would exceed CAPTURES.nest_id varchar(7).
  rejected <- run_inspector_rule_for_test(
    capture_format, data.frame(nest_id = "-BA33112", site = "KT")
  )
  expect_identical(rejected$variable, "nest_id")
})

test_that("a used two-digit tally suggests the first three-digit tally", {
  nest_tally <- inspector_rule_for_test("NESTS", "NEST_014 discovery tally")
  nest <- data.frame(
    nest_id = "BA3399", site = "KT", species = "BADO",
    nest_state = "S", date = "2026-11-29", time_visit = "09:00"
  )
  history <- data.frame(nest_id = "B3399", nest_state = "S")
  result <- run_inspector_rule_for_test(nest_tally, nest, history)
  expect_equal(nrow(result), 1L)
  expect_match(result$reason, "BA33100", fixed = TRUE)
})
