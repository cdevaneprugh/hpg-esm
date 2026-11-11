#!/bin/bash
# Build the `neon-forcing` conda env for the NCAR-NEON CLM forcing pipeline:
# solve the env, source-install the 10 R packages on no conda channel, smoke-test.
# Needs internet access and some CPU time for the source compiles (on an HPC
# cluster, run it in an interactive compute session rather than on a login node,
# where process limits can kill long compiles).
# Prerequisites: conda on PATH; no system compiler modules loaded (the build
#   uses conda's own toolchain, and a system gcc on PATH can leak into it).
# Usage:  bash scripts/neon_forcing/setup/build_env.sh
set -euo pipefail

ENV_NAME="neon-forcing"
# self-locating: environment.yml / install_source_pkgs.R / Makevars.conda are siblings
# of this script (scripts/neon_forcing/setup/), so derive the dir from the script path.
PROJ_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_YML="${PROJ_DIR}/environment.yml"
INSTALL_R="${PROJ_DIR}/install_source_pkgs.R"
# NCAR-NEON fork: git submodule at the repo root by default (setup/ -> neon_forcing/
# -> scripts/ -> repo root); override with NCAR_NEON_DIR.
REPO_ROOT="$(cd "${PROJ_DIR}/../../.." && pwd)"
export NCAR_NEON_DIR="${NCAR_NEON_DIR:-${REPO_ROOT}/NCAR-NEON}"

command -v conda >/dev/null 2>&1 || { echo "ERROR: conda not found on PATH"; exit 1; }

[[ -f "${ENV_YML}"   ]] || { echo "ERROR: missing ${ENV_YML}";   exit 1; }
[[ -f "${INSTALL_R}" ]] || { echo "ERROR: missing ${INSTALL_R}"; exit 1; }
[[ -d "${NCAR_NEON_DIR}/gapFilling/pack/NEON.gf" ]] || {
  echo "ERROR: NEON.gf not found under ${NCAR_NEON_DIR}; run 'git submodule update --init' or set NCAR_NEON_DIR."; exit 1; }

echo "=== [1/3] Create/update env '${ENV_NAME}' (strict channel priority) ==="
if conda env list | awk '{print $1}' | grep -qx "${ENV_NAME}"; then
  CONDA_CHANNEL_PRIORITY=strict conda env update -n "${ENV_NAME}" -f "${ENV_YML}" --prune
else
  CONDA_CHANNEL_PRIORITY=strict conda env create -f "${ENV_YML}"
fi

# shellcheck disable=SC1091
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate "${ENV_NAME}"

# supply our own Makevars with lenient C flags (-std=gnu17 etc.) so old v4-era
# snapshot packages (e.g. locfit) compile with conda's modern gcc; it does NOT set
# CC (conda's activated toolchain stays the compiler). Stray ~/.R config stays out.
export R_MAKEVARS_USER="${PROJ_DIR}/Makevars.conda"
export R_ENVIRON_USER=/dev/null
unset R_LIBS_USER R_LIBS 2>/dev/null || true

# check -- these MUST print x86_64-conda-linux-gnu-*, not a system compiler path
echo "R library : $(Rscript -e 'cat(.libPaths()[1])')"
echo "CC  : $(R CMD config CC)"; echo "CXX : $(R CMD config CXX)"; echo "FC  : $(R CMD config FC)"

echo "=== [2/3] Install source-only R packages ==="
Rscript "${INSTALL_R}"

echo "=== [3/3] Smoke test ==="
Rscript -e '
pkgs <- c("rhdf5","ncdf4","reshape2","ggplot2","gridExtra","knitr","naniar","Rfast",
          "neonUtilities","googleCloudStorageR","dplyr","tidyr","REddyProc",
          "eddy4R.base","eddy4R.qaqc","NEON.gf")
ok <- vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)
print(data.frame(package = pkgs, available = ok), row.names = FALSE)
if (any(!ok)) { cat("MISSING:", paste(pkgs[!ok], collapse=", "), "\n"); quit(status = 1L) }
cat("\nAll required packages load.\n")'
echo "=== DONE: env '${ENV_NAME}' ready ==="
