# Docs audit — working to-do (2026-10-21)

Working directory for the second-pass docs review. Reports here:

- `hpg-esm-docs-audit-261020.md` — first pass (factual audit; MAJOR/MODERATE/MINOR fixes landed in hpg-esm-docs `67ec329..ef1fc44`)
- `hpg-esm-docs-prose-review-261020.md` — second pass (prose / story review)
- `lc-history-261021.md` — trace of the Lc determination and the plausibility-check history (item 2 / item 3 research)

**Rule:** no edit to `hpg-esm-docs` without explicit approval, one item at a time.

## Claude

- [x] Start this list; move the review docs from `~` into this directory (2026-10-21)
- [x] Confirm the pipeline computes Lc at run time rather than hard-coding it; report the current production value → `lc-history-261021.md` §1
- [x] Trace the plausibility script and its outputs back through commits and `audit/` → `lc-history-261021.md` §2
- [x] **Item 2.2 (Lc narrative)** — applied 2026-10-21 to `swenson/index.md:42` and `osbs-implementation.md` (Result subsection); committed hpg-esm-docs `193618e`
- [x] **Item 2.2b (Lc "how")** — applied 2026-10-21 as an *Implementation* paragraph under *Solution: restricted-wavelength FFT*; committed hpg-esm-docs `193618e`. Original spec: — add an *Implementation* paragraph under *Solution: restricted-wavelength FFT* on `osbs-implementation.md` that walks the chain in code order (`spatial_scale.py`): Laplacian of the mosaic → 2-D FFT → radial binning into 30 log-spaced wavelength bins → fit window [20 m, 2 × max hillslope length] (`_locate_peak` `lmin`/`lmax`; the cutoff is a fit-window bound, not a filter on the DEM or spectrum) → Gaussian and lognormal peak fits, selected by peak sharpness ≥ 1.5 then goodness-of-fit, with linear (t-score > 2) and flat fallbacks → Lc → A_thresh = int(0.5 Lc²). Note the 50 px edge blend/zero settings and state that 20 m is an empirical choice from the cutoff sweep. ~120 words; draft into `lc-history-261021.md` §3 for approval, then apply with 2.2
- [~] **Item 2.3 (plausibility PASS labels)** — PARKED 2026-10-21 by the user. User's recollection: the PI signed off in person (date unrecorded in the repos), and the checks were run on the full domain at some point but those results may no longer exist. Proposed wording in `lc-history-261021.md` §4 (variant (a), "on review with the PI") stands ready; §5 has the second-pass findings (paper's criterion is "typical ridge DTND ≈ Lc", not max(); the script's 0.90 figure is not in the paper; only surviving domain-wide DTND data point is Phase B at Lc = 300, P95/Lc ≈ 1.6)
- [~] Option: re-run both checks on the production domain at Lc = 355.98 m (~15 min job) — parked with 2.3
- [x] Item 2.4 (`src/` identical → Fortran identical) — applied 2026-10-21 to `lateral-flow-and-routing.md:16, :191`; committed hpg-esm-docs `193618e`
- [~] Item 2.1 (origin story) — dropped per user: work predates these repos; user handles it
- [~] Items 2.5–2.8 (duplication, register, unit spacing, bold density) — deferred to the reorganization pass
- [x] Tools-side: Phase C summary annotated 2026-10-21 (dated annotation appended; original text left verbatim per the phase-file convention) — covers the 300→356 m outcome, the Check 1 FAIL→P95 history, and the wrong P95 entries (1.228 / 0.983) in the 02-17 table; committed hpg-esm-tools `7384e1f`
- [x] Tools-side: STATUS locked-table Lc and A_thresh rows reframed as computed values dated 2026-02-26 (method locked 02-11); FFT-cutoff row unchanged; 2026-02-11 change-log line corrected — committed hpg-esm-tools `7384e1f`

## Release packaging (added 2026-10-21) — HIGH PRIORITY

Target layout: a **new, separate** minimal release repo (created by the user) holding only the R4 files, with the two forks as git submodules; each component archived on Zenodo with its own DOI, and records linked by related identifiers. `hpg-esm-tools` stays as-is for ongoing development and the PI's use (keeps its MIT license, phases, audits, everything). The path generalization (R1) was done in `hpg-esm-tools` on branch `uf-production` (uncommitted as of 2026-11-11); those generalized copies are what gets copied into the new repo, then renamed/moved per R4. Both forks have local commits (R1). The release repo itself is not created yet.

- [ ] **R1. De-hard-code paths so the pipeline runs from the release repo and its submodules (IMPORTANT).** Mostly done; only the rerun is left.
  - **Shipping scripts:** DONE 2026-10-22 on `hpg-esm-tools` branch `uf-production` (uncommitted). Every script finds the repo root from its own location; pysheds via `PYSHEDS_DIR` (default `<root>/pysheds`), NCAR-NEON via `NCAR_NEON_DIR` (default `<root>/NCAR-NEON`), raw archive via `NEON_DIRDNLD` (default `data/neon_raw/OSBS`); `module load` / `conda activate ctsm` lines removed; comments and NetCDF attrs generalized. Static checks only.
  - **SLURM wrappers** (`run_pipeline_production.sh`, `merit_regression.sh`, `run_forcing.sh`, `#SBATCH` log paths, the detached-HEAD branch print): moot, the wrappers don't ship. Locally they still export the old `PYSHEDS_FORK`, which the scripts no longer read; set `PYSHEDS_DIR` if you keep using them.
  - **inside the NCAR-NEON fork:** DONE 2026-11-11, fork `26636cb` (`uf-osbs`, pushed 2026-11-11). `flow.api.clm.R` reads `NEON_DIRDNLD` as the *site-level* archive (e.g. `data/neon_raw/OSBS`, same meaning as `download_raw.R` and `splice_2017_precip.py`), falls back to upstream's `tempdir()`, and stops if the archive is missing. Same commit: `created_by` ← `NEON_CREATED_BY` (default: system user), `created_from` = basename only, `supported_by` ← `NEON_SUPPORTED_BY` (default: upstream's NSF line). Untested; check with one annual window + `ncdump -h`.
  - **pysheds fork:** DONE 2026-11-11, fork `77f884e` (branch `uf-osbs`, renamed from `uf-development` 2026-11-11; pushed; old remote branch deleted): removed `.test-mutations.json`; synthetic-DEM generators plot to `data/synthetic_valley/plots/` (or `$PLOT_DIR`); README + one `pgrid.py` comment lose phase/STATUS/run_pipeline references. Comments/dev scripts only; run `pytest tests/` before tagging (expect 83 pass / 33 skip).
  - **Remaining:** after the R4 moves, rerun the validation and the production pipeline from the release layout and confirm identical results (Lc 355.98 m, `c260505` parameters; outputs in `output/validation_<timestamp>/` and `output/osbs_<timestamp>/`). User runs this.
- [x] R2. Fork READMEs — DONE 2026-11-11: fork sections prepended above the upstream READMEs (pysheds `e708bfb`, pushed; NCAR-NEON `57931e2`, pushed). Add the release-repo URL once it exists. Original spec: pysheds: provenance = upstream `mdbartos/pysheds` history + Swenson's `pgrid.py` from `swensosc/pysheds@d98738d` (copied in `7b20e8e`) + our UTM/CRS changes, tests, and the 83-pass/33-skip suite. NCAR-NEON: the edit table from the hpg-esm-docs forcing page.
- [ ] R3. Tag both forks; pin each submodule to its fork's release-tag commit; archive each on Zenodo (GitHub integration if it lists forks, else manual `git archive` upload). Licenses stay per-component: release repo BSD-3-Clause (R9), pysheds GPL-3, NCAR-NEON AGPL-3.
- [ ] **R4. Release-repo layout — LOCKED 2026-11-11 (user).** Files are renamed/moved during the migration, not in `hpg-esm-tools`.

  ```
  OSBS_Representative_Hillslope/
    ├── README.md                 # overview, clone --recursive, quick start, data sources, citation request
    ├── LICENSE                   # BSD-3-Clause (ours + Swenson's copyright lines)
    ├── CITATION.cff              # paper + software metadata
    ├── environment.yml           # Python env for everything except the forcing generator
    ├── .gitmodules               # pysheds, NCAR-NEON
    ├── .gitignore                # data/** except water_mask.tif; output/
    │
    ├── pysheds/                  # submodule → cdevaneprugh/pysheds @ release tag
    ├── NCAR-NEON/                # submodule → cdevaneprugh/NCAR-NEON @ release tag
    │
    ├── data/
    │   ├── README.md             # every input: source, DOI/URL, version, expected path, which script makes/uses it
    │   ├── neon/                 # download_tiles.py → dtm/, slope/, aspect/ (233/231/231 tiles)
    │   ├── nwi/                  # user-downloaded NWI HU8_03080103 (cited, not shipped)
    │   ├── mosaics/              # dtm/slope/aspect.tif (Zenodo or stitch_mosaic.py)
    │   │   └── water_mask.tif    # tracked in git
    │   ├── merit/                # n30w095_dem.tif (user-downloaded; validation input)
    │   ├── reference/            # Swenson's published hillslopes_0.9x1.25_c240416.nc (validation reference)
    │   └── neon_raw/OSBS/        # download_raw.R archive (~11 GB)
    │
    ├── output/                   # gitignored; one timestamped dir per run
    │   ├── osbs_<timestamp>/
    │   ├── validation_<timestamp>/
    │   └── neon_forcing/OSBS/atm/
    │
    └── scripts/
        ├── osbs_representative_hillslope.py   # main pipeline (was run_pipeline.py)
        ├── validation_and_regression.py       # MERIT check vs Swenson (was merit_regression.py)
        ├── hillslope_shared/
        │   ├── __init__.py
        │   ├── spatial_scale.py
        │   └── hillslope_params.py
        ├── data_prep/
        │   ├── download_tiles.py
        │   ├── stitch_mosaic.py
        │   └── generate_water_mask.py
        └── ncar_neon_forcing/
            ├── README.md
            ├── download_raw.R
            ├── splice_2017_precip.py
            └── setup/
                ├── environment.yml       # neon-forcing R env
                ├── build_env.sh
                ├── install_source_pkgs.R
                └── Makevars.conda
  ```

  Code changes the layout requires (make them in the release repo's copies):
  - **Imports:** one copy of the shared modules (byte- and AST-identical across both copies since the 2026-05-12 split, checked 2026-10-22). Both root scripts import `from hillslope_shared.<module> import ...`; only the pysheds `sys.path` line remains.
  - **Repo-root detection:** the two pipeline scripts move up a level, so `REPO_ROOT` becomes `parent.parent`. Scripts in `data_prep/` and `ncar_neon_forcing/` keep three levels.
  - **Input paths:** `mosaics/production/` → `mosaics/` (`stitch_mosaic.py`, `generate_water_mask.py`, pipeline). `HU8_03080103_Watershed/` → `nwi/` (`generate_water_mask.py`).
  - **Output paths:** pipeline `output/osbs/<date>_<desc>/` → `output/osbs_<timestamp>/`. Validation `scripts/merit_validation/output/` → `output/validation_<timestamp>/`. Forcing `data/datm/neon_OSBS/custom/OSBS/atm` → `output/neon_forcing/OSBS/atm` (`splice_2017_precip.py`; `DIROUT` in the forcing README).
  - **Submodule name:** `NCAR-NEON/`, matching the fork's repo name (decided 2026-11-11; the one hyphenated name in the repo). The current defaults in `build_env.sh`, `install_source_pkgs.R` and the forcing README already use it, so no change is needed.
  - **Empty data dirs:** each `data/` subdirectory gets a `.gitkeep` or a short README so it exists after cloning.
  - **Root `environment.yml` (conda-forge):** python 3.12, numpy, scipy, rasterio, pyproj, geopandas, xarray, netCDF4, matplotlib, plus pysheds' runtime dependencies (affine, geojson, looseversion, numba, pandas, scikit-image), since pysheds runs from the submodule rather than being installed.

  Excluded: SLURM wrappers, `make_osbs_scrip.py` (pending the PI agenda item), `phases/`, `STATUS.md`, `audit/`, `docs/`, KML/figure/diagnostic scripts, `case.analyzer`, `hillslope.analysis`, forcing QC/regression/size/smoke scripts.
- [ ] R5. Data deposit (CC-BY): `hillslopes_osbs_production_c260505.nc` as a loose file + the four pipeline input rasters (R11) + the 101 forcing files as one zip (Zenodo caps a record at 100 files; total ~16 MB), with a README naming the pipeline and NCAR-NEON DOIs, the 2017 precip splice, and `dtlimit = -1`.
  - **Fix metadata on copies of the deposit files first** (`ncatted`, global attributes only; data values untouched; originals in `data/` and `output/` left as-is):
    - 101 forcing files (atm; also eval if shipped): `created_by` is "David Durden" → your name; `created_from` is an absolute `/blue/...` path → basename; optionally `supported_by` → the DOE grant line; add a `history` line for the 2017 precip splice (`splice_2017_precip.py` adds none today; the six 2017 Jul–Dec files carry only `PRECTmms_fqc = 5`).
    - `hillslopes_osbs_production_c260505.nc`: `source` says "…processed with hpg-esm-tools/swenson pipeline" → "OSBS 1 m NEON LiDAR; representative-hillslope pipeline after Swenson & Lawrence (2025)"; `bin_scheme` says "Phase E.5 TAI-focused 24-bin (locked 2026-05-04)" → "TAI-focused 24-bin raw-HAND scheme" (both match the generalized `run_pipeline.py`).
    - The four rasters carry no path metadata (checked 2026-11-11).
- [ ] R6. Link the records (requires / isDerivedFrom / isSupplementTo the paper).
- [x] R7. Repo decision — RESOLVED 2026-10-21 (user): a new repo containing only the release scripts, created by the user; `hpg-esm-tools` is not split and stays the development repo.
- [ ] R9. License the new release repo **BSD-3-Clause**, matching Swenson's `Representative_Hillslopes`. LICENSE carries two copyright lines: ours (2026, Cooper DeVane-Prugh) and "Copyright (c) 2024, swensosc". Rationale: our modules are derived from his BSD-3 code, and one BSD-3 license covers both; clause 3 (no endorsement using the authors' names) suits the goal. Citation cannot be a license condition (no OSI license requires it) — it is requested via `CITATION.cff` + README. Data and docs stay CC-BY-4.0 (which does legally require attribution). Forks keep GPL-3 / AGPL-3; submodules are pointers and do not change the release repo's license. `hpg-esm-tools` keeps MIT.
- [ ] R10. Add Swenson's BSD-3 notice (copyright line + conditions + disclaimer, per his clause 1) to the release-repo files derived from his code (R4 names): `scripts/hillslope_shared/spatial_scale.py` ("Adapted from Swenson & Lawrence (2025) Representative Hillslopes codebase"), `scripts/hillslope_shared/hillslope_params.py`, `scripts/validation_and_regression.py`, and probably `scripts/osbs_representative_hillslope.py` (follows his code, with `rh:`/`tu:` line references) — or one NOTICE file listing them. Today none of our files carry any copyright/license header. Side note: the same copies in the public `hpg-esm-tools` technically owe the notice too; low priority, user's call.
- [ ] R11. Pipeline input data (decided 2026-10-22). The pipeline reads exactly four rasters, from `data/mosaics/` in the release layout (today `data/mosaics/production/`, `run_pipeline.py:149-153`): `dtm.tif` 263 MB, `slope.tif` 285 MB, `aspect.tif` 361 MB, `water_mask.tif` 2 MB (10000×9000, LZW).
  - **GitHub:** track only `water_mask.tif` in the release repo. The three mosaics exceed GitHub's 100 MB per-file limit, and Git LFS was rejected (quota; LFS objects are left out of the source zip Zenodo archives).
  - **Zenodo:** all four rasters go in the data deposit (R5). The README points to that DOI, and to `download_tiles.py` → `stitch_mosaic.py` for rebuilding the mosaics from NEON.
  - **Citations:** NEON DP3.30024.001 and DP3.30025.001 by DOI (RELEASE-2026; 2023-05 collection, R4C5–R12C14 subset); confirm NEON's current data license (believed CC BY 4.0). NWI: USFWS National Wetlands Inventory, HUC8 03080103, September 2024 database extract (provenance in today's `data/HU8_03080103_Watershed/README.md`; moves into `data/README.md`, with the exact files `generate_water_mask.py` expects under `data/nwi/`). NWI is cited only, not redistributed or downloaded by a script; a newer extract may differ from the shipped mask.
  - **Small code fix:** the pipeline (`run_pipeline.py:888-903` today, `osbs_representative_hillslope.py` in the release) continues with an all-zero mask when `water_mask.tif` is missing, producing a no-lake file with only a warning. Make it an error that points to the Zenodo record and `generate_water_mask.py`.
  - `water_mask_pre_holefill.tif` is a leftover backup from the hole-fill fix (no script reads it); not shipped.
- [ ] R12. Move the per-script docs into the root README. With both pipeline scripts at `scripts/` root, only `ncar_neon_forcing/` keeps a README. Needs a home: `scripts/merit_validation/README.md` (inputs, expected correlations, pass criteria: all six within 0.01, Lc within 5% of 763 m; ~10–20 min, ~48 GB) → root README "Validation" section; pipeline run notes (memory ~64 GB, the four inputs, the smoke-test setting, output contents) → "Running the pipeline" section.
- [ ] R13. `.gitignore` for `data/`: a plain `data/**` also hides `data/README.md`, the `.gitkeep` files and `water_mask.tif`. Ignore files, not directories (git can't re-include a file inside an ignored directory): e.g. `data/**/*` then `!data/**/`, `!data/README.md`, `!data/**/.gitkeep`, `!data/mosaics/water_mask.tif`; plus `output/`. Check with `git status --ignored` after the move.
- [ ] R14. Validation inputs in `data/README.md` (R11 only covers NEON and NWI): MERIT DEM `n30w095_dem.tif` → `data/merit/` (source URL; check the license — believed non-commercial, so not redistributed); Swenson's `hillslopes_0.9x1.25_c240416.nc` → `data/reference/` (DOI 10.5065/w01j-y441; not redistributed). Both user-downloaded, same as today's `merit_validation/README.md`.
- [ ] R15. Docs site → release repo. 12 hpg-esm-docs pages reference `hpg-esm-tools` paths (`swenson/scripts/osbs/`, `merit_validation/output/`, `merit_regression.sh`, `make_osbs_scrip.py`, `neon_forcing/setup/`, …) and link `github.com/cdevaneprugh/hpg-esm-tools` 24 times (counted 2026-11-11, `docs/archive/` excluded). Once the release repo exists, point methods/reproduction links at its files and R4 names. Fits the compact rewrite; docs edits need approval per the rule above.
- [ ] R8. Record mismatch: user says the custom NEON forcing is used in production runs, but STATUS/Phase I still show I8 adoption open and `osbs.swenson.spinup` CRUNCEP-driven; the hpg-esm-docs forcing page ("Adoption status") and NEON Sites page also say "handed to the PI". Needs the adopting case + date from the user, then a record update.

## For the user

### PI meeting agenda
- [ ] **Routing-on cases hit CTSM Issue #1432 (found 2026-10-21, read-only).** The PI's newest cases `osbs5-6`, `-7`, `-8`, `-8a` run `use_hillslope_routing = .true.` in single-point mode (`PTS_LAT=29.689282`, `LND_DOMAIN_MESH` UNSET) — the exact configuration the Phase H Track A mesh workaround (`make_osbs_scrip.py`) exists for. Evidence in `osbs5-8a.clm2.h0.0621-01.nc`: gridcell `area` masked (spval), `VOLUMETRIC_STREAMFLOW` = 1.23e34 m³/s. The PI's `HillslopeHydrologyMod.F90` SourceMod still computes `nhill_per_landunit` from `grc%area` (lines 576–592). His `SoilHydrologyMod.F90` SourceMod also uses `grc%area` inside lateral flow (lines 2398, 2424; not in stock CTSM) — not yet read closely, so unknown whether soil-water fluxes are affected or only diagnostics. Questions: (1) Are these the runs going into the paper? (2) If so, switch to the mesh workaround (Phase H Track A, verified `grc%area = 90.006 km²`) and rerun? (3) Ask Claude to trace lines 2398/2424 before the meeting if needed.
- [ ] **Release consequence:** `make_osbs_scrip.py` ships only if the paper's runs are routing-on (then also the mesh setup steps); otherwise it stays out (R4). If it ships, it needs a place in the R4 layout — probably `scripts/` root next to the pipeline.
- [ ] **NEON forcing adoption (R8):** which production case uses the custom forcing, and since when — the record still says I8 is open.
- [ ] **Lc plausibility sign-off (item 2.3):** when the PI signed off on P95 in place of max(DTND).

- [ ] Lc plausibility checks (parked): PI signed off in person — pin down when, and whether any full-domain run results survive outside the repos (emails, old scratch dirs, SLURM accounting is no help: `sacct` on HiPerGator only reaches back to ~2026-04-19 (about 180 days), so no February–March 2026 job is recorded)
- [ ] Origin story (pre-2026 work, condensed repos) — user handles separately
- [ ] After the to-do list is cleared: read the docs in full, assemble a rough methods draft, run it by the PI
- [ ] Independently verify the numbers
- [ ] Then: the compact rewrite of the pages (with Claude)
