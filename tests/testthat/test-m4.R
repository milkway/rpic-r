test_that("rpic_m4 expands macros to pic", {
  expect_identical(
    rpic_m4("define(`node', `box \"$1\"')node(a); arrow; node(b)\n"),
    "box \"a\"; arrow; box \"b\"\n"
  )
  # lines as a vector, defines from R values
  expect_identical(rpic_m4(c("box wid W", "circle rad R"), define = list(W = 2, R = 0.25)),
                   "box wid 2\ncircle rad 0.25")
  expect_identical(rpic_svg(rpic_m4("define(`b', `box')b; b")), rpic_svg("box; box"))
})

test_that("rpic_m4 reads inputs and includes from the given directories", {
  dir <- tempfile("rpic-m4-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE))
  writeLines("define(`labelled', `box \"$1\" wid WIDTH')dnl", file.path(dir, "shapes.m4"))
  writeLines("define(`sky', `blue')dnl", file.path(dir, "colors.m4"))
  out <- rpic_m4("include(`colors.m4')labelled(sky)", include = dir, inputs = "shapes.m4",
                 define = c(WIDTH = "1.5"))
  expect_identical(out, "box \"blue\" wid 1.5")
})

test_that("m4 failures are rpic_error conditions with the source line", {
  e <- tryCatch(rpic_m4("box\ninclude(`no-such-file.m4')\n", name = "fig.m4"),
                rpic_error = function(e) e)
  expect_s3_class(e, "rpic_error")
  expect_identical(e$info$kind, "m4")
  expect_equal(e$info$line, 2)
  expect_match(conditionMessage(e), "m4:fig.m4:2: cannot open `no-such-file.m4'", fixed = TRUE)
})

test_that("m4 warnings are rpic_warning conditions and the text still comes back", {
  expect_warning(out <- rpic_m4("len(`a', `b')"), class = "rpic_warning",
                 regexp = "excess arguments")
  expect_identical(out, "1")
})

test_that("the built-in m4 runs nothing and stops runaway macros", {
  marker <- tempfile("made-by-m4-")
  out <- rpic_m4(sprintf("syscmd(`touch %s')box", marker))
  expect_identical(out, "box")
  expect_false(file.exists(marker))
  expect_error(rpic_m4("define(`f', `f(f($1))')f(x)"), class = "rpic_error",
               regexp = "stack overflow")
  expect_error(rpic_m4("define(`f', `f')f", call_limit = 1000), class = "rpic_error")
})

test_that("rpic_m4 validates its arguments", {
  expect_error(rpic_m4(1), "must be a string")
  expect_error(rpic_m4("box", define = c("a")), "must be named")
  expect_error(rpic_m4("box", call_limit = 0), "call_limit")
  expect_error(rpic_m4("box", include = NA_character_), "character vector")
})

test_that("rpic_circuit_macros honours the option and reports absence", {
  dir <- tempfile("cm-")
  dir.create(dir)
  old <- options(rpic.circuit_macros = dir)
  on.exit({
    options(old)
    unlink(dir, recursive = TRUE)
  })
  writeLines("", file.path(dir, "libcct.m4"))
  # an incomplete copy (no svg.m4) is not taken
  expect_false(identical(rpic_circuit_macros(error = FALSE), normalizePath(dir)))
  writeLines("", file.path(dir, "svg.m4"))
  expect_identical(rpic_circuit_macros(), normalizePath(dir))
})

test_that("a numeric definition is written with a decimal point and in full", {
  old <- options(OutDec = ",", digits = 3)
  on.exit(options(old))
  expect_identical(
    trimws(rpic_m4("box wid W", define = list(W = 1.23456789))),
    "box wid 1.23456789"
  )
  expect_identical(trimws(rpic_m4("X", define = c(X = "a b"))), "a b")
})

test_that("a Circuit_macros source draws when the library is installed", {
  cm <- rpic_circuit_macros(error = FALSE)
  skip_if(is.na(cm), "Circuit_macros is not installed")
  src <- ".PS\ncct_init\nresistor(right_ elen_)\ncapacitor(down_ elen_)\n.PE\n"
  svg <- rpic_m4(src, include = cm, inputs = "svg.m4") |> rpic_svg()
  expect_match(svg, "^<svg")
})
