# CRAN comments — rpic 0.20.0 (update)

This is an update of rpic 0.12.1 (on CRAN since 2026-11-02). It tracks the
upstream engine from 0.12.1 to 0.20.0 and adds to the R API: `pic()` source
objects with pipe-first verbs, GeoJSON/sf export of georeferenced drawings
(`rpic_geojson()`, `rpic_sf()`, MapLibre layers), and `rpic_m4()` for m4
sources. See NEWS.md.

* The functions of 0.12.1 are kept; there are no reverse dependencies.
* The minimum Rust version moves from 1.88 to 1.89 (`SystemRequirements:
  rustc (>= 1.89.0)`, enforced at configure time by `tools/msrv.R`); the
  CRAN check machines ran rustc 1.92 or newer when 0.12.1 was checked.
* `inst/AUTHORS` is regenerated from the refreshed dependency graph
  (`data-raw/authors.R`, 176 crates).

## R CMD check results

0 errors | 0 warnings | 1 note

* Size of tarball: 14.2 MB, from the vendored Rust sources (see below).
* win-builder R-devel also reports "Possibly misspelled words in
  DESCRIPTION: Aplevich" — a surname (J. D. Aplevich, author of dpic and
  Circuit_macros), spelled correctly.

## Rust code (CRAN policy compliance)

The package statically links compiled Rust code via the extendr framework:

* `SystemRequirements: Cargo (Rust's package manager), rustc` is declared;
  `tools/msrv.R` verifies the toolchain and reports `cargo`/`rustc` versions
  during configure.
* All crate dependencies are fetched from crates.io by version (the engine
  crates `rpic-core`/`rpic-render` are published there) and **vendored** into
  `src/rust/vendor.tar.xz`; on CRAN the build runs **offline**
  (`--offline -j 2`, at most 2 jobs) and fails closed if the vendored
  sources are missing.
* Authorship/copyright of the vendored crates is acknowledged in
  `Authors@R` (`cph`) and itemized in `inst/AUTHORS` (crate, version,
  license, authors); full license texts ship inside the vendored sources.
* Build leftovers (`.cargo`, `vendor/`, `target/`) are removed by the
  Makevars cleanup targets.

## Package size

The source tarball (14.2 MB; 0.12.1 was 15.7 MB) exceeds the usual size
guideline because of the vendored Rust sources (`src/rust/vendor.tar.xz`), which the CRAN Rust policy requires
for offline builds. The vendored archive is xz-compressed and contains only
crate sources.

## Test environments

* local macOS (R 4.6, rustc stable)
* win-builder R-devel (2026-12-17 r91109 ucrt, offline vendored build):
  Status 1 NOTE (the spelling note above)
* GitHub Actions ubuntu-latest (R release, rustc stable) — R CMD check runs
  against the vendored, offline build on every push/PR.
