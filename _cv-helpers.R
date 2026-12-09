# ===========================================================================
# _cv-helpers.R — turns the CSV files in data/ into the CV sections.
#
# You should not need to touch this file.
# To update the CV, edit the spreadsheets in data/ :
#
#   data/events.csv        entries with a date on the right
#                          (jobs, education, training, skills, ...)
#   data/publications.csv  papers, preprints, preregistrations, abstracts
#   data/conferences.csv   talks and posters at conferences
#   data/bullets.csv       plain lists (teaching, awards, invited talks, ...)
#
# data/README.md explains every column.
#
# Two rules that apply to all the files:
#   * inside a cell you can use markdown: **bold**, *italic*, [text](link)
#   * in the "details" column, separate several bullet points with |
# ===========================================================================

cv_data_dir <- "data"


# --- reading the files ------------------------------------------------------

# Read one CSV; every cell comes back as text, empty cells as "".
#
# Saving one of these files from Excel changes it in two ways that used to
# break the render, so both are handled here instead of being assumed:
#   - the separator becomes ";" on an Italian computer and "," elsewhere,
#     so it is read off the header line rather than fixed;
#   - the file may come back in Windows-1252 instead of UTF-8, which turns
#     every accented letter into an error, so it is converted if needed.
cv_read <- function(file) {
  path <- file.path(cv_data_dir, file)
  if (!file.exists(path)) {
    stop("Cannot find the data file '", path, "'.", call. = FALSE)
  }

  txt <- rawToChar(readBin(path, "raw", file.size(path)))
  Encoding(txt) <- "UTF-8"
  if (is.na(iconv(txt, "UTF-8", "UTF-8"))) {            # not UTF-8: Excel
    txt <- iconv(rawToChar(readBin(path, "raw", file.size(path))),
                 "WINDOWS-1252", "UTF-8")
  }

  header <- sub("\n.*", "", txt)
  sep <- if (nchar(gsub("[^;]", "", header)) >
             nchar(gsub("[^,]", "", header))) ";" else ","

  d <- utils::read.csv(
    text        = txt,
    sep         = sep,
    colClasses  = "character",
    check.names = FALSE,
    na.strings  = character(0)
  )
  d[] <- lapply(d, trimws)
  d
}

# Value of one column for one row; "" if the column does not exist.
cv_get <- function(row, name) {
  value <- row[[name]]
  if (is.null(value) || length(value) == 0 || is.na(value)) "" else value
}

# The rows of `file` that belong to `section`.
cv_rows <- function(file, section) {
  d <- cv_read(file)
  if (is.null(d$section)) return(d)
  keep <- d$section == section
  if (!any(keep)) {
    stop("No rows with section = '", section, "' in ", file, ".\n",
         "Sections found in that file: ",
         paste(unique(d$section), collapse = ", "), call. = FALSE)
  }
  d[keep, , drop = FALSE]
}

# "a | b | c" -> c("a", "b", "c")
cv_items <- function(x) {
  if (!nzchar(x)) return(character(0))
  items <- trimws(unlist(strsplit(x, "|", fixed = TRUE)))
  items[nzchar(items)]
}


# --- links ------------------------------------------------------------------
#
# Long addresses like "https://doi.org/10.1016/j.neuropsychologia.2025.109210"
# are ugly on the page and break badly across lines in the PDF. So the link
# still points at the full address, but what you read is a short version:
#
#   https://doi.org/10.1016/j.xxx   ->  doi:10.1016/j.xxx
#   https://osf.io/8hefb/           ->  osf.io/8hefb
#
CV_URL_PATTERN <- '(?<!\\]\\()(?<!<)https?://[^\\s<>]*[^\\s<>(),.;:!?\\]]'

# The short text shown instead of the full address.
cv_url_text <- function(url) {
  short <- sub("^https?://", "", url)
  short <- sub("^www\\.", "", short)
  if (grepl("^doi\\.org/", short)) {
    short <- paste0("doi:", sub("^doi\\.org/", "", short))
  } else {
    short <- sub("/$", "", short)
  }
  short
}

# Replace every address in `x` using the function `make(url)`.
cv_replace_urls <- function(x, make) {
  found <- gregexpr(CV_URL_PATTERN, x, perl = TRUE)
  regmatches(x, found) <- lapply(
    regmatches(x, found),
    function(urls) if (length(urls)) vapply(urls, make, character(1)) else urls
  )
  x
}

# Characters that would be read as formatting inside a markdown link text.
cv_escape_md <- function(x) gsub("([][_*])", "\\\\\\1", x)

# Clickable address, short text (raw-HTML sections).
cv_link_html <- function(x) {
  cv_replace_urls(x, function(url) {
    paste0("<a href='", url, "' target='_blank' rel='noopener noreferrer'>",
           cv_url_text(url), "</a>")
  })
}

# Clickable address, short text (markdown sections: the web page and the PDF).
cv_link_md <- function(x) {
  cv_replace_urls(x, function(url) {
    paste0("[", cv_escape_md(cv_url_text(url)), "](", url, ")")
  })
}

# Add a full stop at the end, unless there already is some punctuation.
cv_stop <- function(x) {
  # ignore closing markdown (** or *) so "**Perugini, A.**" gets no second dot
  if (!nzchar(x) || grepl("[.!?][*_]*$", x)) x else paste0(x, ".")
}

# Glue the non-empty pieces together with `sep`.
cv_join <- function(..., sep = " ") {
  pieces <- c(...)
  paste(pieces[nzchar(pieces)], collapse = sep)
}


# --- dates ------------------------------------------------------------------
#
# Some labels depend on whether a date has passed ("[planned]", "accepted
# at"). Typed by hand they go out of date as soon as the event happens, so
# they are worked out from the date instead.

# TRUE if the last "Mon. YYYY" written in `x` is a month that has ended.
# FALSE if there is no such date, so nothing changes by accident.
cv_is_past <- function(x) {
  found <- regmatches(x, gregexpr(
    "(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\\.? +[0-9]{4}", x))[[1]]
  if (!length(found)) return(FALSE)
  last <- found[length(found)]
  mon  <- match(substr(last, 1, 3), month.abb)
  year <- as.integer(sub(".*([0-9]{4})$", "\\1", last))
  next_month <- as.Date(sprintf("%d-%02d-01", year + (mon == 12), mon %% 12 + 1))
  next_month <= Sys.Date()
}

# "[planned]" is written once, when something is scheduled, and disappears
# by itself once its date has passed.
cv_planned <- function(x) {
  if (grepl("[planned]", x, fixed = TRUE) && cv_is_past(x)) {
    x <- trimws(gsub(" ?\\[planned\\]", "", x))
  }
  x
}


# ===========================================================================
# events.csv — entries with a date on the right
# ===========================================================================
cv_events <- function(section) {
  d <- cv_rows("events.csv", section)
  out <- ""

  for (i in seq_len(nrow(d))) {
    row     <- d[i, , drop = FALSE]
    what    <- cv_get(row, "what")
    where   <- cv_get(row, "where")
    when    <- cv_planned(cv_get(row, "when"))
    icon    <- cv_get(row, "icon")
    details <- vapply(cv_items(cv_get(row, "details")), cv_planned, character(1))

    # What goes on the right-hand side: the date, or - for entries that have
    # no date, such as languages and software - the level.
    right <- when
    sub   <- where
    if (!nzchar(right)) {
      right <- where
      sub   <- ""
    }

    if (knitr::is_html_output()) {
      heading <- cv_join(icon, what)
      block <- paste0('<div class="cvevent">\n',
                      '  <div class="cvevent-left">\n',
                      '    <strong>', heading, '</strong>\n')
      if (nzchar(sub)) {
        block <- paste0(block, '    <div class="cvevent-where">', sub, '</div>\n')
      }
      if (length(details)) {
        block <- paste0(block, '    <ul>\n')
        for (item in details) {
          block <- paste0(block, '      <li>', cv_link_html(item), '</li>\n')
        }
        block <- paste0(block, '    </ul>\n')
      }
      block <- paste0(block, '  </div>\n',
                      '  <div class="cvevent-right">', right, '</div>\n',
                      '</div>\n\n')
    } else {
      # \cvdate is defined in cv.qmd: it pushes the text to the right margin
      header <- paste0("**", what, "**")
      if (nzchar(right)) header <- paste0(header, " \\cvdate{", right, "}")
      lines <- header
      if (nzchar(sub)) lines <- c(lines, paste0("_", sub, "_"))
      block <- paste0(paste(lines, collapse = "  \n"), "\n")
      if (length(details)) {
        block <- paste0(block, "\n")
        for (item in details) {
          block <- paste0(block, "  - ", cv_link_md(item), "\n")
        }
      }
      block <- paste0(block, "\n")
    }

    out <- paste0(out, block)
  }

  knitr::asis_output(out)
}


# ===========================================================================
# publications.csv — one numbered list per "status"
# ===========================================================================

# Authors (year). Title. *Journal*. **Label:** <link>. Note
cv_reference <- function(row) {
  authors <- sub("[,;]\\s*$", "", cv_get(row, "authors"))
  year    <- cv_get(row, "year")
  title   <- sub("\\.\\s*$", "", cv_get(row, "title"))
  journal <- cv_get(row, "journal")
  volume  <- cv_get(row, "volume")
  url     <- cv_get(row, "url")
  label   <- cv_get(row, "url_label")
  note    <- cv_get(row, "note")

  ref <- authors
  if (nzchar(year)) {
    ref <- cv_join(ref, paste0("(", year, ")."))
  } else if (nzchar(ref) && nzchar(title)) {
    ref <- paste0(ref, ",")
  }
  if (nzchar(title)) ref <- cv_join(ref, paste0(title, "."))
  if (nzchar(journal) || nzchar(volume)) {
    source <- if (nzchar(journal)) paste0("*", journal, "*") else ""
    source <- cv_join(source, volume, sep = ", ")
    ref <- cv_join(ref, paste0(source, "."))
  }
  if (nzchar(url)) {
    link <- paste0("[", cv_escape_md(cv_url_text(url)), "](", url, ").")
    if (nzchar(label)) link <- paste0("**", label, ":** ", link)
    ref <- cv_join(ref, link)
  }
  if (nzchar(note)) ref <- cv_join(ref, cv_stop(note))
  ref
}

cv_publications <- function(status) {
  d <- cv_read("publications.csv")
  keep <- d$status == status
  if (!any(keep)) {
    stop("No rows with status = '", status, "' in publications.csv.\n",
         "Values found in that file: ",
         paste(unique(d$status), collapse = ", "), call. = FALSE)
  }
  d <- d[keep, , drop = FALSE]

  out <- ""
  for (i in seq_len(nrow(d))) {
    out <- paste0(out, i, ". ", cv_reference(d[i, , drop = FALSE]), "\n\n")
  }
  knitr::asis_output(out)
}


# ===========================================================================
# conferences.csv — numbered list of talks and posters
# ===========================================================================
# One talk or poster, as one line of text.
cv_conference_entry <- function(row) {
  verb <- cv_get(row, "verb")
  # "accepted at" becomes "presented at" once the conference is over,
  # so it never has to be changed by hand
  if (grepl("^accepted", verb) && cv_is_past(cv_get(row, "date"))) {
    verb <- sub("^accepted (at|for)", "presented at", verb)
  }

  presented <- cv_join(
    if (nzchar(cv_get(row, "type"))) paste0("**", cv_get(row, "type"), "**") else "",
    verb
  )
  where_when <- cv_join(
    cv_get(row, "event"), cv_get(row, "location"), cv_get(row, "date"),
    sep = ", "
  )

  entry <- cv_join(
    cv_stop(cv_get(row, "authors")),
    cv_stop(cv_get(row, "title")),
    cv_stop(cv_join(presented, where_when))
  )
  if (nzchar(cv_get(row, "url"))) {
    entry <- cv_join(entry, paste0(cv_link_md(cv_get(row, "url")), "."))
  }
  entry
}

cv_conferences <- function() {
  d <- cv_read("conferences.csv")

  out <- ""
  for (i in seq_len(nrow(d))) {
    out <- paste0(out, i, ". ", cv_conference_entry(d[i, , drop = FALSE]), "\n\n")
  }
  knitr::asis_output(out)
}


# ===========================================================================
# References: write a paper or a talk once, mention it anywhere
#
# In bullets.csv, "{pub: Tails or Types}" is replaced by the full entry from
# publications.csv whose title starts with those words, and "{conf: ...}" by
# the one from conferences.csv. A paper's status, year and journal are then
# written in one place only and stay the same everywhere it is mentioned.
# ===========================================================================
cv_expand_refs <- function(x) {
  tags <- regmatches(x, gregexpr("\\{(pub|conf): *[^}]+\\}", x))[[1]]
  for (tag in tags) {
    kind <- sub("^\\{(pub|conf):.*$", "\\1", tag)
    what <- trimws(sub("^\\{(pub|conf): *([^}]+)\\}$", "\\2", tag))
    file <- if (kind == "pub") "publications.csv" else "conferences.csv"
    d    <- cv_read(file)
    hit  <- which(startsWith(tolower(d$title), tolower(what)))
    if (length(hit) != 1) {
      stop(tag, " matches ", length(hit), " titles in ", file,
           ": it must match exactly one. Write more words of the title.",
           call. = FALSE)
    }
    row   <- d[hit, , drop = FALSE]
    entry <- if (kind == "pub") cv_reference(row) else cv_conference_entry(row)
    x <- sub(tag, entry, x, fixed = TRUE)
  }
  x
}


# ===========================================================================
# bullets.csv — plain lists, with optional sub-headings
#
#   kind = "text"   -> the row becomes a normal paragraph
#   kind = anything else (or empty) -> the row becomes a bullet point
#   subsection      -> starts a new sub-heading (leave empty if not needed)
# ===========================================================================
cv_bullets <- function(section, heading = "###") {
  d <- cv_rows("bullets.csv", section)

  # "{total}" = the sum of the "(n)" at the end of this section's bullets
  # (e.g. the number of reviewed papers), so it is never counted by hand
  counts <- regmatches(d$text, regexpr("\\([0-9]+\\)\\s*$", d$text))
  total  <- sum(as.integer(gsub("[^0-9]", "", counts)))

  out     <- ""
  current <- NULL
  in_list <- FALSE

  for (i in seq_len(nrow(d))) {
    row     <- d[i, , drop = FALSE]
    sub     <- cv_get(row, "subsection")
    text    <- gsub("{total}", total, cv_get(row, "text"), fixed = TRUE)
    text    <- cv_link_md(cv_expand_refs(cv_planned(text)))
    details <- vapply(cv_items(cv_get(row, "details")), cv_planned, character(1))
    is_text <- identical(cv_get(row, "kind"), "text")

    if (nzchar(sub) && !identical(sub, current)) {
      if (in_list) { out <- paste0(out, "\n"); in_list <- FALSE }
      out <- paste0(out, heading, " ", sub, "\n\n")
      current <- sub
    }

    if (is_text) {
      if (in_list) { out <- paste0(out, "\n"); in_list <- FALSE }
      out <- paste0(out, text, "\n\n")
      for (item in details) {
        out <- paste0(out, "- ", cv_link_md(item), "\n")
        in_list <- TRUE
      }
    } else {
      out <- paste0(out, "- ", text, "\n")
      for (item in details) {
        out <- paste0(out, "    - ", cv_link_md(item), "\n")
      }
      in_list <- TRUE
    }
  }

  knitr::asis_output(paste0(out, "\n"))
}


# ===========================================================================
# Check the data for mistakes that would otherwise go unnoticed
#
# Run once at the top of cv.qmd. It never stops the render: it lists what
# looks wrong in the render log (the "Background Jobs" pane in RStudio), with
# the file, the row number as Excel shows it, and the column.
# ===========================================================================
cv_check <- function(qmd = "cv.qmd") {
  found <- character(0)

  # the sections / statuses cv.qmd actually shows: a row whose name is not
  # among them (a typo, say "educaton") would silently disappear from the CV
  calls <- regmatches(readLines(qmd, warn = FALSE),
                      regexpr('cv_(events|bullets|publications)\\("[^"]+"\\)',
                              readLines(qmd, warn = FALSE)))
  used <- function(fun) sub('.*\\("([^"]+)"\\)', "\\1", calls[startsWith(calls, fun)])

  shown <- list(
    "events.csv"       = list(col = "section", ok = used("cv_events")),
    "bullets.csv"      = list(col = "section", ok = used("cv_bullets")),
    "publications.csv" = list(col = "status",  ok = used("cv_publications"))
  )

  for (file in c("events.csv", "publications.csv", "conferences.csv", "bullets.csv")) {
    d <- cv_read(file)
    for (i in seq_len(nrow(d))) {
      where <- paste0(file, ", row ", i + 1)            # + 1: the header row

      if (!is.null(shown[[file]])) {
        value <- d[[shown[[file]]$col]][i]
        if (!value %in% shown[[file]]$ok) {
          found <- c(found, paste0(where, ": ", shown[[file]]$col, " '", value,
                                   "' is not used in cv.qmd, so this row is not shown"))
        }
      }

      for (col in names(d)) {
        x <- d[[col]][i]
        # Excel reads things like "47, e148" as a number and saves "4,7E+149"
        if (grepl("^-?[0-9]+([.,][0-9]+)?E[+-]?[0-9]+$", x)) {
          found <- c(found, paste0(where, ", ", col, ": '", x,
                                   "' looks like Excel turned it into a number"))
        }
        if (col == "url" && nzchar(x) && !grepl("^https?://", x)) {
          found <- c(found, paste0(where, ", url: '", x, "' does not start with http"))
        }
      }
    }
  }

  if (length(found)) {
    cat("\n=== CV CHECK: please look at ===\n",
        paste0("  - ", found, "\n"), "\n", file = stderr(), sep = "")
  }
  invisible(found)
}
