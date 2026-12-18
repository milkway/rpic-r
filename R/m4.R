# m4 before pic: rpic_m4() expands a Circuit_macros (or any m4) source with
# the engine's built-in m4, and rpic_circuit_macros() finds the library.

#' Expand m4 source to pic
#'
#' [Circuit_macros](https://ctan.org/pkg/circuit-macros), by Dwight Aplevich,
#' is a library of **m4** macros that write pic. `rpic_m4()` runs m4 over a
#' source and returns the pic text, ready for any `rpic_*()` function: what
#' `m4 -I dir svg.m4 fig.m4` prints, with no m4 installed. The m4 is built
#' into the engine (the [rm4](https://milkway.github.io/rm4/) crate) and is
#' tested against GNU m4, byte for byte.
#'
#' @param src m4 source: a single string, or several lines as a character
#'   vector.
#' @param include directories searched by m4's `include` and for `inputs`
#'   (m4's `-I`). For Circuit_macros: [rpic_circuit_macros()].
#' @param inputs files processed before `src`, in order, found through
#'   `include` (as `m4 svg.m4 lib.m4 fig.m4` reads them). For Circuit_macros
#'   drawn by rpic: `"svg.m4"`.
#' @param define macros defined before anything is read (m4's `-D`): a
#'   named vector or list, `c(NAME = "value")`.
#' @param name what m4's messages call the source.
#' @param call_limit the largest number of macro calls the expansion may
#'   make, or `NULL` for no limit. m4 can loop for ever: set it for source
#'   you did not write.
#' @return the pic text, a single string.
#' @section What the built-in m4 may do:
#' It reads files (`include`, `inputs`). It runs nothing: `syscmd` and
#' `esyscmd` have no shell behind them and `mkstemp` creates no file. A
#' macro that recurses without end is an error, not a hang.
#' @section Errors and warnings:
#' An m4 failure is an `rpic_error` condition (`info$kind` is `"m4"`, and
#' `info$line` the line of `src` when m4 names one). What m4 reports without
#' failing is raised as `rpic_warning` conditions. Errors that pic reports
#' afterwards carry positions in the expanded text, which is the value of
#' this function.
#' @examples
#' rpic_m4("define(`node', `box \"$1\" wid 0.6')node(a); arrow; node(b)")
#' rpic_m4("box wid W", define = c(W = 2)) |> rpic_svg() |> nchar()
#'
#' \dontrun{
#' # a Circuit_macros source (needs the library, which TeX Live ships)
#' src <- ".PS\ncct_init\nresistor(right_ elen_); llabel(,R_1,)\n.PE"
#' rpic_m4(src, include = rpic_circuit_macros(), inputs = "svg.m4") |>
#'   rpic_svg()
#' }
#' @seealso [rpic_circuit_macros()]; `pic(circuits = TRUE)` for the native
#'   circuit library, which needs no m4.
#' @export
rpic_m4 <- function(src, include = character(), inputs = character(),
                    define = NULL, name = "stdin", call_limit = NULL) {
  call <- sys.call()
  if (inherits(src, "rpic_source")) src <- unclass(src)[[1]]
  if (!is.character(src) || anyNA(src)) {
    stop("`src` must be a string of m4 source.", call. = FALSE)
  }
  src <- enc2utf8(paste(src, collapse = "\n"))
  # the engine reads UTF-8: strings in another encoding are converted here
  chr <- function(x, what) {
    if (!is.character(x) || anyNA(x)) {
      stop(sprintf("`%s` must be a character vector.", what), call. = FALSE)
    }
    enc2utf8(x)
  }
  include <- path.expand(chr(include, "include"))
  inputs <- chr(inputs, "inputs")
  define <- if (is.null(define)) character() else define
  if (length(define) && (is.null(names(define)) || any(!nzchar(names(define))))) {
    stop("`define` must be named: c(NAME = \"value\").", call. = FALSE)
  }
  # a value as text: strings as they are, numbers with a decimal point and
  # full precision whatever `OutDec`, `digits` and `scipen` say
  as_text <- function(v) {
    if (is.numeric(v)) {
      v <- trimws(formatC(v, digits = 15, format = "g", decimal.mark = "."))
    } else if (!is.character(v)) {
      v <- as.character(v)
    }
    enc2utf8(paste(v, collapse = " "))
  }
  values <- vapply(define, as_text, "")
  if (!is.null(call_limit) &&
        !(is.numeric(call_limit) && length(call_limit) == 1L && !is.na(call_limit) && call_limit >= 1)) {
    stop("`call_limit` must be NULL or a positive number.", call. = FALSE)
  }
  limit <- if (is.null(call_limit) || is.infinite(call_limit)) 0 else call_limit
  res <- rpic_m4_(src, include, inputs, enc2utf8(as.character(names(define))),
                  unname(values), enc2utf8(as.character(name)[1]), as.numeric(limit))
  text <- .rpic_value(res, call)
  for (w in res$warnings) {
    warning(structure(
      class = c("rpic_warning", "warning", "condition"),
      list(message = w, call = call, info = list(kind = "m4", message = w))
    ))
  }
  text
}

#' The directory of Circuit_macros
#'
#' Finds the Circuit_macros library on this machine, for
#' `rpic_m4(include = )`. It looks, in order, at the `rpic.circuit_macros`
#' option, at the `CIRCUIT_MACROS` environment variable, and at the TeX
#' distribution (`doc/latex/circuit-macros` under `TEXMFDIST`, asked from
#' `kpsewhich`), which is where TeX Live and MiKTeX install it. rpic does
#' not ship the library: it is distributed under the LaTeX Project Public
#' License from [CTAN](https://ctan.org/pkg/circuit-macros).
#'
#' @param error what to do when the library is not found: `TRUE` (the
#'   default) raises an error that says how to get it, `FALSE` returns
#'   `NA`.
#' @return the directory, a string (it holds `libcct.m4` and `svg.m4`).
#' @examples
#' rpic_circuit_macros(error = FALSE)
#' @export
rpic_circuit_macros <- function(error = TRUE) {
  ok <- function(d) {
    is.character(d) && length(d) == 1L && !is.na(d) && nzchar(d) &&
      all(file.exists(file.path(d, c("libcct.m4", "svg.m4"))))
  }
  candidates <- c(getOption("rpic.circuit_macros", NA_character_),
                  Sys.getenv("CIRCUIT_MACROS", NA_character_))
  for (d in candidates) if (ok(d)) return(normalizePath(d))
  kpse <- Sys.which("kpsewhich")
  if (nzchar(kpse)) {
    roots <- tryCatch(
      suppressWarnings(system2(kpse, "--var-value=TEXMFDIST", stdout = TRUE, stderr = FALSE)),
      error = function(e) character()
    )
    for (root in unlist(strsplit(roots, .Platform$path.sep, fixed = TRUE))) {
      d <- file.path(root, "doc", "latex", "circuit-macros")
      if (ok(d)) return(normalizePath(d))
    }
  }
  if (!isTRUE(error)) return(NA_character_)
  stop(
    "Circuit_macros was not found. Install it with TeX Live or MiKTeX ",
    "(package `circuit-macros`) or from https://ctan.org/pkg/circuit-macros, ",
    "then set options(rpic.circuit_macros = \"<its directory>\").",
    call. = FALSE
  )
}
