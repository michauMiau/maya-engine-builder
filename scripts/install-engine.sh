#!/usr/bin/env bash
set -euo pipefail

ENGINE="${1:-maya}"
PROJECT="${2:-.}"
REPO="${MAYA_ENGINE_REPO:-michauMiau/maya-engine-builder}"
TAG="${MAYA_ENGINE_TAG:-}"
PATCH_NO_NVCC="${PATCH_NO_NVCC:-0}"

if [ ! -f "${PROJECT}/maya.py" ]; then
  echo "not a project-maya checkout: ${PROJECT}/maya.py missing" >&2
  exit 1
fi

case "${ENGINE}" in
  maya|maya-ds4|maya-mm3|maya-hy4|maya-ik2|maya-qwen4moe|maya-nemochonk) ;;
  *) echo "unknown engine: ${ENGINE}" >&2; exit 1 ;;
esac

PROJECT="$(cd "${PROJECT}" && pwd)"
BUILD="${PROJECT}/build"
ZIP_NAME="${ENGINE}.zip"

if [ -n "${TAG}" ]; then
  URL="https://github.com/${REPO}/releases/download/${TAG}/${ZIP_NAME}"
elif [ -f "${PROJECT}/VERSION" ]; then
  V="$(tr -d ' \n\r' < "${PROJECT}/VERSION")"
  if curl -fsSL -o /dev/null "https://github.com/${REPO}/releases/download/v${V}/${ZIP_NAME}"; then
    URL="https://github.com/${REPO}/releases/download/v${V}/${ZIP_NAME}"
  else
    URL="https://github.com/${REPO}/releases/latest/download/${ZIP_NAME}"
  fi
else
  URL="https://github.com/${REPO}/releases/latest/download/${ZIP_NAME}"
fi

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
ZIP="${TMP}/${ZIP_NAME}"

echo "downloading ${URL}"
curl -fL --retry 3 -o "${ZIP}" "${URL}"

mkdir -p "${BUILD}"

if [ -e "${BUILD}/${ENGINE}" ]; then
  mv "${BUILD}/${ENGINE}" "${BUILD}/${ENGINE}.bak.$(date +%s)"
fi
if [ -e "${BUILD}/MAYA-BUILD.json" ]; then
  mv "${BUILD}/MAYA-BUILD.json" "${BUILD}/MAYA-BUILD.json.bak.$(date +%s)"
fi

unzip -o "${ZIP}" -d "${BUILD}"

# Engine zips hold only the binary + stamps. CUDA libs ship once in cuda-libs.zip;
# keep an existing build/lib across engine updates instead of downloading it again.
if [ ! -d "${BUILD}/lib" ]; then
  LIBS_URL="${URL%/*}/cuda-libs.zip"
  echo "downloading ${LIBS_URL}"
  curl -fL --retry 3 -o "${TMP}/cuda-libs.zip" "${LIBS_URL}"
  unzip -o "${TMP}/cuda-libs.zip" -d "${BUILD}"
fi

[ -f "${BUILD}/${ENGINE}" ] || { echo "engine file missing: ${BUILD}/${ENGINE}" >&2; exit 1; }
[ -f "${BUILD}/MAYA-BUILD.json" ] || { echo "MAYA-BUILD.json missing in ${BUILD}" >&2; exit 1; }
[ -d "${BUILD}/lib" ] || { echo "lib/ missing in ${BUILD}" >&2; exit 1; }

if [ "${PATCH_NO_NVCC}" = "1" ]; then
  python3 "$(dirname "${BASH_SOURCE[0]}")/patch-maya-no-nvcc.py" "${PROJECT}"
fi

echo "inserted ${ENGINE} -> ${BUILD}/${ENGINE}"
echo "stamp    -> ${BUILD}/MAYA-BUILD.json"
echo "libs     -> ${BUILD}/lib"
