
fake_response <- function(status, body) {
  structure(list(status = status, body = body), class = "fake_response")
}

# Records every httr call and replays canned responses.
mock_httr <- function(env, token_status = 200) {
  calls <- list()
  testthat::local_mocked_bindings(
    status_code = function(response) response$status,
    content = function(x, as = "text", encoding = "UTF-8", ...) x$body,
    .package = "httr",
    .env = env
  )
  testthat::local_mocked_bindings(
    POST = function(url, body, encode, ...) {
      calls[[length(calls) + 1L]] <<- list(method = "POST", url = url, body = body, encode = encode)
      if (token_status != 200) return(fake_response(token_status, "{}"))
      fake_response(200, '{"access_token":"tok123"}')
    },
    GET = function(url, query = list(), config = NULL, ...) {
      calls[[length(calls) + 1L]] <<- list(method = "GET", url = url, query = query)
      if (grepl("/profiles$", url)) {
        fake_response(200, '{"profiles":[{"profileId":"p1"},{"profileId":"p2"}]}')
      } else if (grepl("/profiles/", url)) {
        id <- sub(".*/profiles/", "", url)
        fake_response(200, sprintf('{"profileId":"%s","givenName":"A"}', id))
      } else if (grepl("/groups$", url)) {
        fake_response(200, '{"groups":[{"id":"g1"}]}')
      } else {
        fake_response(200, '{"id":"g1","name":"Football"}')
      }
    },
    .package = "httr",
    .env = env
  )
  calls_env <- environment()
  function() calls
}

test_that("fetch_vald_metadata uses the new token endpoint with audience", {
  get_calls <- mock_httr(environment())
  res <- fetch_vald_metadata("id", "secret", "tenant", verbose = FALSE)
  calls <- get_calls()
  post <- calls[[1]]
  expect_equal(post$method, "POST")
  expect_equal(post$url, "https://auth.prd.vald.com/oauth/token")
  expect_equal(post$body$audience, "vald-api-external")
  expect_equal(post$body$grant_type, "client_credentials")
  expect_equal(post$encode, "form")
  expect_false(any(vapply(calls, function(c) grepl("security.valdperformance.com", c$url), logical(1))))
  expect_equal(nrow(res$profiles), 2)
  expect_equal(nrow(res$groups), 1)
})

test_that("fetch_vald_metadata builds endpoints from region", {
  get_calls <- mock_httr(environment())
  fetch_vald_metadata("id", "secret", "tenant", region = "euw", verbose = FALSE)
  urls <- vapply(get_calls(), function(c) c$url, character(1))
  expect_true("https://prd-euw-api-externalprofile.valdperformance.com/profiles" %in% urls)
  expect_true("https://prd-euw-api-externaltenants.valdperformance.com/groups" %in% urls)
  expect_false(any(grepl("prd-aue-", urls)))

  get_calls <- mock_httr(environment())
  fetch_vald_metadata("id", "secret", "tenant", verbose = FALSE)
  urls <- vapply(get_calls(), function(c) c$url, character(1))
  expect_true("https://prd-aue-api-externalprofile.valdperformance.com/profiles" %in% urls)
})

test_that("fetch_vald_metadata rejects invalid region and failed token requests", {
  expect_error(fetch_vald_metadata("id", "secret", "tenant", region = "EUW", verbose = FALSE), "region")
  expect_error(fetch_vald_metadata("id", "secret", "tenant", region = c("aue", "use"), verbose = FALSE), "region")
  mock_httr(environment(), token_status = 401)
  expect_error(fetch_vald_metadata("id", "secret", "tenant", verbose = FALSE), "Status: 401")
})

test_that("standardize_vald_metadata errors clearly without a profile id column", {
  profiles <- data.frame(givenName = "A", stringsAsFactors = FALSE)
  groups <- data.frame(id = "g1", name = "Football", stringsAsFactors = FALSE)
  expect_error(
    standardize_vald_metadata(profiles, groups, verbose = FALSE),
    "No profile id column found"
  )
})

mock_valdr <- function(env, tests, trials_fun) {
  state <- new.env()
  state$start_dates <- list()
  testthat::local_mocked_bindings(
    set_start_date = function(start_date) {
      state$start_dates[[length(state$start_dates) + 1L]] <- if (is.null(start_date)) "<NULL>" else start_date
      invisible(NULL)
    },
    get_forcedecks_tests_only = function(...) tests,
    get_forcedecks_trials_only = trials_fun,
    .package = "valdr",
    .env = env
  )
  state
}

test_that("fetch_vald_batch handles zero tests", {
  skip_if_not_installed("valdr")
  state <- mock_valdr(environment(), data.frame(testId = character()), function(x) stop("should not be called"))
  res <- NULL
  expect_message(res <- fetch_vald_batch("2020-01-01T00:00:00Z", verbose = TRUE), "No tests found")
  expect_equal(nrow(res$trials), 0)
  expect_named(res, c("tests", "trials", "failed_chunks"))
  expect_equal(nrow(res$failed_chunks), 0)
  expect_equal(state$start_dates[[length(state$start_dates)]], "<NULL>")
})

test_that("fetch_vald_batch reports failed chunks", {
  skip_if_not_installed("valdr")
  tests <- data.frame(testId = paste0("t", 1:5), athleteId = "a")
  state <- mock_valdr(environment(), tests, function(chunk) {
    if (any(chunk$testId == "t3")) stop("timeout")
    data.frame(testId = chunk$testId, value = 1)
  })
  expect_warning(
    res <- fetch_vald_batch("2020-01-01T00:00:00Z", chunk_size = 2, verbose = FALSE),
    "1 of 3 chunk"
  )
  expect_equal(nrow(res$trials), 3)
  expect_equal(res$failed_chunks$chunk, 2L)
  expect_equal(res$failed_chunks$start_row, 3L)
  expect_equal(res$failed_chunks$end_row, 4L)
  expect_match(res$failed_chunks$error, "timeout")
})

test_that("fetch_vald_batch returns empty failed_chunks when all chunks succeed", {
  skip_if_not_installed("valdr")
  tests <- data.frame(testId = paste0("t", 1:3), athleteId = "a")
  mock_valdr(environment(), tests, function(chunk) data.frame(testId = chunk$testId, value = 1))
  res <- fetch_vald_batch("2020-01-01T00:00:00Z", chunk_size = 2, verbose = FALSE)
  expect_equal(nrow(res$trials), 3)
  expect_equal(nrow(res$failed_chunks), 0)
  expect_named(res$failed_chunks, c("chunk", "start_row", "end_row", "error"))
})

test_that("fetch_vald_batch errors and resets start date when every chunk fails", {
  skip_if_not_installed("valdr")
  tests <- data.frame(testId = paste0("t", 1:3), athleteId = "a")
  state <- mock_valdr(environment(), tests, function(chunk) stop("boom"))
  expect_error(
    fetch_vald_batch("2020-01-01T00:00:00Z", chunk_size = 2, verbose = FALSE),
    "No trial data was successfully fetched. 2 chunk\\(s\\) failed"
  )
  expect_equal(state$start_dates[[length(state$start_dates)]], "<NULL>")
})
