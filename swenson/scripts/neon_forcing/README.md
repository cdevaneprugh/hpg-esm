# NEON → DATM forcing pipeline

Builds site-specific atmospheric forcing for CTSM at OSBS from the NEON flux-tower
record, using NCAR-NEON's generator (`flow.api.clm.R`) run fully offline. The
NCAR-NEON fork lives at the repository root as a git submodule (`NCAR-NEON/`).

The pipeline has two steps: download the raw NEON tower products into a local
archive, then run the generator against that archive with no network access. A
post-processing step repairs the 2017 precipitation gap. Method and verification
are described on the documentation site's *NEON Atmospheric Forcing* page.

## Files

**`setup/`** — one-time conda environment build:

| File | Purpose |
|------|---------|
| `setup/environment.yml` | conda spec for the `neon-forcing` env (r-base **4.2** + conda-satisfiable packages + toolchain; source-only packages built by `install_source_pkgs.R`) |
| `setup/build_env.sh` | Builds the env: conda solve → source install → smoke test (checks the compiler is conda's) |
| `setup/install_source_pkgs.R` | Installs the R packages on no conda channel (`neonUtilities`, `REddyProc`, `eddy4R.base`/`qaqc` @898a72d, `NEON.gf`) from dated CRAN snapshots |
| `setup/Makevars.conda` | Lenient C flags (`-std=gnu17` …) so the older snapshot packages compile with conda's modern gcc; wired in via `R_MAKEVARS_USER` |

**Pipeline** (run in the `neon-forcing` env unless noted):

| File | Purpose |
|------|---------|
| `download_raw.R` | **Step 1**: raw NEON download → `data/neon_raw/OSBS/` (idempotent; scope with `NEON_START` / `NEON_END`) |
| `../../NCAR-NEON/TowerTools_ForcingData/flow.api.clm.R` | **Step 2**: offline generator → monthly DATM NetCDFs under `data/datm/neon_OSBS/custom/OSBS/atm/` |
| `splice_2017_precip.py` | **Step 3**: fills the 2017 Jul–Dec primary-gauge outage from the secondary tipping-bucket gauge (DP1.00045); post-processing only, flags `PRECTmms_fqc = 5` (main Python env) |

**Environment note:** this is a reconstruction of the software stack NCAR-NEON's
v4 forcing release was built with, not a modern build. `r-base` is pinned to
**4.2** because `ffbase` (a hard `eddy4R.base` dependency) is archived and will not
build on newer R; the source layer resolves against the four dated CRAN snapshots
NCAR-NEON's v4 `renv.lock` used, and `Makevars.conda` lets that older C code compile
under conda's gcc. The aim is fidelity to the pre-built v4 forcing.

## 1. Build the environment

Needs conda on `PATH`, internet access, and some CPU time for source compiles. On
an HPC cluster, use an interactive compute session rather than a login node, and
do not load system compiler modules.

```bash
git submodule update --init          # fetches NCAR-NEON/ (holds NEON.gf + the generator)
bash scripts/neon_forcing/setup/build_env.sh
conda activate neon-forcing
```

`build_env.sh` uses `NCAR-NEON/` at the repository root; set `NCAR_NEON_DIR` to use
a clone elsewhere.

## 2. Download the raw tower data

```bash
export NEON_TOKEN=<token>            # optional; needed where NEON's /data/ endpoint returns 403
Rscript scripts/neon_forcing/download_raw.R
```

Full record (2016-08 → 2025-06, RELEASE-2026) is ~11 GB of zips. Set
`NEON_DIRDNLD` to put the archive somewhere other than `data/neon_raw/OSBS`.

## 3. Generate the forcing

Run the generator in annual windows (REddyProc's gap-filling needs at least 90 days
of flux data, so monthly windows fail). It is configured entirely by environment
variables:

```bash
export METHPARAFLOW=1                          # read the settings below from the environment
export SITE=OSBS
export DATEBGN=2018-01-01 DATEEND=2018-12-31   # one annual window per run
export DIROUT="$PWD/data/datm/neon_OSBS/custom"
export NEON_DIRDNLD="$PWD/data/neon_raw/OSBS"  # the archive from step 2
export LOWMEM=FALSE                            # LOWMEM=TRUE is broken upstream
export TMPDIR=/path/with/space                 # working copies of the zips go here
Rscript NCAR-NEON/TowerTools_ForcingData/flow.api.clm.R
```

Each annual window needs roughly 32–64 GB of memory. On a cluster, submit the
command through your batch scheduler.

## 4. Repair the 2017 precipitation gap

```bash
python scripts/neon_forcing/splice_2017_precip.py            # dry run
python scripts/neon_forcing/splice_2017_precip.py --apply    # writes the six 2017 files (backs them up first)
```

## Using the forcing in CTSM

A cycled spinup on this forcing needs `dtlimit = -1` on both NEON streams in
`user_nl_datm_streams`; without it, CDEPS stops at the cycle boundary.
