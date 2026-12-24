# Fetches fresh R ecosystem data for the screensaver and writes feeds.json

library(httr2)
library(jsonlite)
library(xml2)

safe_get_json <- function(url, headers = list()) {
  tryCatch({
    req <- request(url) |>
      req_headers(`User-Agent` = "rstats-screensaver-bot", !!!headers) |>
      req_timeout(15)
    req_perform(req) |> resp_body_json()
  }, error = function(e) {
    message("Failed JSON fetch: ", url, " (", e$message, ")")
    NULL
  })
}

# 1. Posit & tidyverse GitHub repos + exported functions from NAMESPACE
fetch_github_org <- function(org, n = 6) {
  url <- paste0("https://api.github.com/orgs/", org, "/repos?sort=pushed&per_page=", n)
  repos <- safe_get_json(url)
  if (is.null(repos)) return(list())

  lapply(repos, function(r) {
    ns_url <- paste0("https://raw.githubusercontent.com/", r$full_name, "/", r$default_branch, "/NAMESPACE")
    exports <- tryCatch({
      txt <- request(ns_url) |> req_timeout(10) |> req_perform() |> resp_body_string()
      m <- regmatches(txt, gregexpr("(?<=export\\()[^),\\s]+", txt, perl = TRUE))[[1]]
      unique(head(gsub('"', '', m), 8))
    }, error = function(e) character(0))

    list(
      name = r$name,
      org = org,
      description = r$description %||% "R package",
      exports = as.list(exports),
      source = paste0("github:", org)
    )
  })
}

# 2. Recent CRAN packages via crandb
fetch_cran_recent <- function(n = 15) {
  data <- safe_get_json(paste0("https://crandb.r-pkg.org/-/latest?limit=", n))
  if (is.null(data)) return(list())
  unname(lapply(data, function(p) {
    list(
      name = p$Package %||% "unknown",
      version = p$Version %||% "0.1.0",
      title = gsub("\n", " ", p$Title %||% ""),
      source = "cran"
    )
  }))
}

# 3. R Weekly Highlights podcast RSS
fetch_rweekly_rss <- function(n = 5) {
  tryCatch({
    doc <- read_xml("https://serve.podhome.fm/rss/33c6f648-f8f0-4a8e-9902-f87148f85d47")
    items <- xml_find_all(doc, ".//item") |> head(n)
    lapply(items, function(it) {
      list(
        title = xml_text(xml_find_first(it, "./title")),
        pub_date = xml_text(xml_find_first(it, "./pubDate")),
        source = "rweekly"
      )
    })
  }, error = function(e) {
    message("Failed R Weekly RSS fetch: ", e$message)
    list()
  })
}

# 4. Bluesky #rstats search (requires BSKY_HANDLE & BSKY_APP_PASSWORD secrets)
fetch_bluesky_rstats <- function(n = 10) {
  handle <- Sys.getenv("BSKY_HANDLE", "")
  app_pw <- Sys.getenv("BSKY_APP_PASSWORD", "")
  if (!nzchar(handle) || !nzchar(app_pw)) {
    message("BSKY credentials not set; skipping Bluesky fetch.")
    return(list())
  }

  sess <- tryCatch({
    request("https://bsky.social/xrpc/com.atproto.server.createSession") |>
      req_body_json(list(identifier = handle, password = app_pw)) |>
      req_timeout(15) |>
      req_perform() |>
      resp_body_json()
  }, error = function(e) {
    message("Bluesky auth failed: ", e$message)
    NULL
  })
  if (is.null(sess) || is.null(sess$accessJwt)) return(list())

  queries <- c(
    "#rstats domain:github.com",
    "#rstats domain:r-universe.dev",
    "#rstats domain:cran.r-project.org"
  )

  extract_url <- function(p) {
    # Check link preview card first
    if (!is.null(p$embed$external$uri)) return(p$embed$external$uri)
    # Fallback to inline link facets
    for (f in (p$record$facets %||% list())) {
      for (feat in (f$features %||% list())) {
        if (!is.null(feat$uri)) return(feat$uri)
      }
    }
    NULL
  }

  results <- list()
  for (q in queries) {
    url <- paste0(
      "https://bsky.social/xrpc/app.bsky.feed.searchPosts?q=",
      utils::URLencode(q, reserved = TRUE),
      "&limit=", n
    )
    res <- safe_get_json(url, headers = list(Authorization = paste("Bearer", sess$accessJwt)))
    if (is.null(res) || is.null(res$posts)) next

    for (p in res$posts) {
      link <- extract_url(p)
      if (is.null(link)) next
      repo <- NA_character_
      if (grepl("github\\.com/[^/]+/[^/]+", link)) {
        m <- regmatches(link, regexpr("(?<=github\\.com/)[^/]+/[^/?#]+", link, perl = TRUE))
        if (length(m) > 0) repo <- m
      }
      txt <- gsub("\n", " ", p$record$text %||% "")
      results[[length(results) + 1]] <- list(
        author = p$author$handle %||% "unknown",
        text = substr(txt, 1, 180),
        url = link,
        github_repo = if (is.na(repo)) NULL else repo,
        source = "bluesky"
      )
    }
  }

  results
}

feeds <- list(
  updated_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
  core = list("xgboost", "arrow", "duckdb", "tidymodels", "dplyr", "tidyr", "recipes", "data.table", "targets"),
  posit = fetch_github_org("posit-dev", 6),
  tidyverse = fetch_github_org("tidyverse", 6),
  cran = fetch_cran_recent(15),
  rweekly = fetch_rweekly_rss(5),
  bluesky = fetch_bluesky_rstats(15)
)

write_json(feeds, "feeds.json", auto_unbox = TRUE, pretty = TRUE)
message("Wrote feeds.json successfully at ", feeds$updated_at)