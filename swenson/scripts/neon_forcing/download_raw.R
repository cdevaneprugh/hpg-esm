#!/usr/bin/env Rscript
# =============================================================================
# download_raw.R -- raw NEON tower download for the OSBS forcing pipeline
# (step 1 of 2). Downloads the NEON tower products that NCAR-NEON's
# flow.api.clm.R consumes into a local archive (DIRDNLD); step 2 runs
# flow.api.clm.R offline against that archive. Idempotent: products already
# present are skipped.
#
# This is driver code only: it calls NEON's neonUtilities package and does
# not copy or modify NEON (AGPL) source.
#
# Requires: the forcing conda environment (setup/environment.yml, built with
#   setup/build_env.sh; neonUtilities >= 2.4.0). A NEON API token in
#   $NEON_TOKEN is optional, but some networks (e.g. some HPC clusters) get
#   HTTP 403 from NEON's /data/ endpoint without one; tokens are free from a
#   NEON user account.
#
# Size: the full 2016-08 .. 2025-06 pull is ~11 GB of zips (~22.6 GB
#   uncompressed).
#
# Usage (from the repository root):
#   Rscript scripts/neon_forcing/download_raw.R
#   NEON_START=2018-01 NEON_END=2018-12 Rscript scripts/neon_forcing/download_raw.R
# =============================================================================

## ---- repository root (two levels above this script's directory) ------------
script_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
REPO_ROOT  <- if (length(script_arg)) {
  normalizePath(file.path(dirname(sub("^--file=", "", script_arg[1])), "..", ".."))
} else {
  getwd()                                         # fallback: run from the repo root
}

## ---- CONFIG (edit these, or set the environment variables) ------------------
SITE     <- "OSBS"                                # NEON site (domain D03)
DIRDNLD  <- Sys.getenv("NEON_DIRDNLD",            # local raw archive; flow.api.clm.R reads
  file.path(REPO_ROOT, "data", "neon_raw", SITE)) #   filesToStack<num>/ from here in place
START    <- Sys.getenv("NEON_START", "2016-08")   # first month (precip-limited full record)
END      <- Sys.getenv("NEON_END",   "2025-06")   # last month (RELEASE-2026 released cut)
RELEASE  <- "RELEASE-2026"                        # released data only ...
PROVIS   <- FALSE                                 # ... exclude provisional (a moving target)
PACK     <- "basic"                               # matches flow.api.clm.R  Pack <- "basic"
TOKEN    <- Sys.getenv("NEON_TOKEN", "")          # NEON API token -- optional; needed where
                                                  #   NEON's /data/ endpoint returns 403

# The products flow.api.clm.R consumes, CORRECTED for verified OSBS availability:
#   - DP1.00006.001 (the script's coded secondary precip) DROPPED: 0 months at OSBS.
#   - DP1.00045.001 (tipping bucket) is OSBS's actual secondary precip -> included.
#   - DP1.00023.001 listed ONCE (the stock script requests it twice: FLDS + Rg).
PRODUCTS <- c(
  "DP4.00200.001",  # eddy-covariance bundle: sonic WIND + T/PSRF/RH gap-fill donors + validation; 2017-02+
  "DP1.00003.001",  # triple aspirated air temp -> TBOT
  "DP1.00004.001",  # barometric pressure       -> PSRF
  "DP1.00001.001",  # 2D wind speed/direction   -> WIND (2D-sensor path)
  "DP1.00098.001",  # relative humidity         -> RH
  "DP1.00023.001",  # net radiometer SW + LW    -> FSDS + FLDS
  "DP1.00024.001",  # PAR                       -> gap-fill input
  "DP1.00014.001",  # direct/diffuse SW         -> gap-fill input
  "DP1.00044.001",  # precip, weighing gauge    -> PRECTmms (primary);   2016-09+
  "DP1.00045.001"   # precip, tipping bucket    -> PRECTmms (secondary); 2016-08+
)
## ---------------------------------------------------------------------------

if (!requireNamespace("neonUtilities", quietly = TRUE)) {
  stop("neonUtilities not found. Activate the `neon-forcing` conda env first\n",
       "  (see scripts/neon_forcing/setup/build_env.sh); neonUtilities 2.4.0 is provided there.")
}

if (!dir.exists(DIRDNLD)) dir.create(DIRDNLD, recursive = TRUE)
message("neonUtilities ", as.character(utils::packageVersion("neonUtilities")))
message("DirDnld: ", DIRDNLD)
message("Site ", SITE, " | ", START, " .. ", END, " | ", RELEASE,
        " | provisional=", PROVIS, " | package=", PACK, "\n")

results <- data.frame(product = PRODUCTS, status = NA_character_,
                      zips = NA_integer_, stringsAsFactors = FALSE)

for (i in seq_along(PRODUCTS)) {
  dp  <- PRODUCTS[i]
  num <- strsplit(dp, "\\.")[[1]][2]              # "DP4.00200.001" -> "00200"
  message("== [", i, "/", length(PRODUCTS), "] ", dp, " ==")
  ok <- tryCatch({
    neonUtilities::zipsByProduct(
      dpID = dp, site = SITE, startdate = START, enddate = END,
      package = PACK, release = RELEASE, include.provisional = PROVIS,
      savepath = DIRDNLD, check.size = FALSE,
      token = if (nzchar(TOKEN)) TOKEN else NA_character_)
    TRUE
  }, error = function(e) { message("  SKIP ", dp, ": ", conditionMessage(e)); FALSE })

  stackdir <- file.path(DIRDNLD, paste0("filesToStack", num))
  nzip <- if (dir.exists(stackdir))
            length(list.files(stackdir, pattern = "\\.zip$", recursive = TRUE)) else 0L
  results$status[i] <- if (ok) "ok" else "skipped"
  results$zips[i]   <- nzip
  message("  -> ", results$status[i], "; ", nzip, " zip(s) in filesToStack", num, "\n")
}

message("==================== SUMMARY ====================")
print(results, row.names = FALSE)
sz <- tryCatch(system(paste("du -sh", shQuote(DIRDNLD), "| cut -f1"), intern = TRUE),
               error = function(e) "?")
message("\nTotal in ", DIRDNLD, ": ", sz, "  (expected ~11 GB)")
message("Note: 0 zips for a product means it is unavailable at ", SITE,
        " for this window/release -- expected only if a product was mis-listed.")
message("Next: run flow.api.clm.R offline against ", DIRDNLD,
        " (see scripts/neon_forcing/README.md).")
