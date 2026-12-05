# Project Maya engine builder (CUDA 13)

Builds `mw00/project-maya` CUDA 13 engines in GitHub Actions and publishes portable zips. No host glibc or loader is bundled, CUDA runtime + other non-system libs ship in `lib/`, RUNPATH `$ORIGIN/lib`. Nothing hardcodes a repo name.

**Assets on release `v<project-maya version>`.** The engine list is read from `maya.ENGINE_TARGETS` in the checked-out project-maya. A new engine `mw00/project-maya` adds is built, bundled, gated, published, and gets a `MAYA-BUILD.json` with no edit here.

- `maya.zip` main engine (GLM path)
- `maya-hy4.zip` Hy4-Flash. Also `maya-ik2.zip`, `maya-ds4.zip`, `maya-mm3.zip`, `maya-ling.zip`, `maya-qwen4moe.zip` when in `maya.ENGINE_TARGETS`.

Latest `maya-hy4.zip`: https://github.com/michauMiau/maya-engine-builder/releases/latest/download/maya-hy4.zip

Each zip: `<engine>`, `lib/`, `BUILD.json`, `MAYA-BUILD.json`, RUNPATH `$ORIGIN/lib`, targets **sm_86 / sm_89 / sm_120** (RTX 30/40/50, `MAYA_ARCHES`), CUDA runtime `libcudart`/`libcublas`. `maya-glm-helper` not packaged. Helper binaries and tests not packaged.

## CI

GitHub Actions workflow `.github/workflows/build-maya-engine.yml`, Ubuntu 24.04 + NVIDIA CUDA 13.4 toolkit, `MAYA_ARCHES` `86;89;120`. Runs on push/PR, `workflow_dispatch`. Rebuilds only when `mw00/project-maya` `MAYA_REF` (default `main`) moves or `force` is set. `.engine-build-state` tracks it. `mw00/project-maya` is used unmodified. Publishes GitHub Release `v<version>`. `MAYA-BUILD.json` written in `Bundle engines`, `src` `setup.source_hash(setup.ENGINE_SOURCES)` on the exact project-maya commit. Repo-aware cache. Nothing reads event bodies, titles, or PR fields; nothing hardcodes this repo name.

## Use a prebuilt engine

Two paths.

### Standalone (no `maya.py`, no CUDA toolkit)

```bash
unzip maya.zip            # <engine>, lib/, BUILD.json, MAYA-BUILD.json
LD_LIBRARY_PATH=lib ./maya --help    # RUNPATH $ORIGIN/lib already; keep lib/ next to it
```

Needs NVIDIA GPU + driver. No `nvcc`. No model for `--help`. `maya generate --pack ...` for main `maya`. `maya.sh` in `mw00/project-maya` is optional.

### With `mw00/project-maya` `maya.py` / `maya.sh`

`maya.py` compiles its own engine by default. `--rebuild` forces it. `maya.py` `exe_for_target("maya-hy4")` is `build/maya-hy4`. `STAMP` is `build/MAYA-BUILD.json`. Skips compiling only when every check holds.

Insert my `maya-hy4.zip`:

```bash
cd project-maya                          # clean mw00/project-maya
curl -L -o /tmp/maya-hy4.zip https://github.com/michauMiau/maya-engine-builder/releases/latest/download/maya-hy4.zip
mkdir -p build
unzip -o /tmp/maya-hy4.zip -d build      # build/maya-hy4, build/lib, MAYA-BUILD.json, BUILD.json
ls -la build/maya-hy4 build/MAYA-BUILD.json build/lib
```

`build/maya-hy4` must be a file, not a directory, and must be my `maya-hy4`, not `maya`. `lib/` at `build/lib`. Clear any project-maya own `build/maya-hy4/` dir first. `MAYA-BUILD.json` at `build/MAYA-BUILD.json`. `RUNPATH $ORIGIN/lib`. 

Skip-compile checks (all must hold): `meta.src == setup.source_hash(setup.ENGINE_SOURCES)`; `set(archs_in_use(pc.archs)) <= meta.archs`; `"maya-hy4" in meta.targets`; not `--rebuild`; no `--nvcc`; no `--host-compiler`. `archs_in_use` unions archs from other installed models in `build/`. Then `maya.py` runs without building. `maya.py` `HY4_EXE=build/maya-hy4`. 

`MAYA-BUILD.json`: `src`, `archs` `[86,89,120]`, `targets`, `backend` `cuda`, `nvcc`, `host_compiler`, `llama`, `lib_dirs`, bundled `lib/`. Matching needs a pristine checkout at `src` `setup.source_hash(setup.ENGINE_SOURCES)`: `src/`, `include/`, `third_party/ggml/`, `CMakeLists.txt`, `cmake/`, `LLAMA_CPP_COMMIT`. `maya.py` is not in `ENGINE_SOURCES`. GPU arch in `archs`, no `--nvcc`/`--host-compiler` mismatch, `nvcc` match or unset. 

### No CUDA toolkit (`nvcc`) on `maya.py`

`maya.py` `check_pc` requires an installed CUDA toolkit and C++ compiler that compiles a test file; `compile_engine` needs `nvcc` if anything isn't already prebuilt. It does not ship `nvcc`. On no-`nvcc` machines use standalone `maya-hy4`, or install CUDA 12+ `nvcc`. 

`scripts/patch-maya-no-nvcc.py` removes only `if nvcc is None`. It is safe only with my prebuilt `maya-hy4` + matching `MAYA-BUILD.json`, no `--rebuild`, no other failing skip check. If any skip check fails, `maya.py` calls `compile_engine` with `nvcc=None`, `Path(nvcc).resolve()` raises `TypeError`, or cmake fails. CUDA runtime still needed. 

```bash
cd project-maya
python3 /path/to/maya-engine-builder/scripts/patch-maya-no-nvcc.py    # or copy it in and run ./patch-maya-no-nvcc.py
# restore: cp maya.py.bak maya.py
```

Path optional, defaults `.`. Executable. Writes `maya.py.bak`. No-op if already patched. Needs exact `nvcc` `problems.append(...)` line; verified `mw00/project-maya` v1.1.94 + v1.2.0. 

Diagnose before blaming `nvcc`: `maya.py` output, `maya-setup.log`, `ls build/`, `ls build/maya-hy4*`, `cat build/MAYA-BUILD.json`, `python3 -c 'import setup;print(setup.source_hash(setup.ENGINE_SOURCES))'`. `nvcc=None`/`TypeError` means a skip check failed; restore `cp maya.py.bak maya.py`. 

## Hy4-Flash

Model `hy4-flash`, engine `maya-hy4`, model set `peasantsmith/Hy4-Flash-Maya-GGUF`, NVIDIA V100+. Serving is `mw00/project-maya` `maya.sh`/`maya.py`, not this repo. `maya-hy4` is not main `maya`. `maya-hy4` has no `generate`, `--serve`, raw GGUF, `--help`. `maya.py`/`maya.sh` handle serving.

Pack GGUF first (not in my zip): `mw00/project-maya` `tools/hy4/pack_gguf.py`. Then `maya-hy4 --pack <model>/maya-hy4 (--ids @file [--gen N] | --kld ref.kld)`.

```bash
git clone https://github.com/mw00/project-maya
cd project-maya
./maya.sh --model hy4-flash-maya-xs        # or hy4-flash-q4_k_m; --hy4-quant, --rebuild, --nvcc, --host-compiler
```

API `http://127.0.0.1:8080`, `/v1`, `/v1/chat/completions`, `/v1/messages`, API key printed, `--api-key`, `--host`, `--port`, `--no-start`. `maya.sh` optional; `maya.py` required for serving; CUDA toolkit `nvcc` required; my engine does not remove it. Packing separate. `mw00/project-maya` source only.

## Notes

- `check_pc` requires `nvcc`. My prebuilt engine removes compiling, not `check_pc`.
- `src` match + `archs` + `targets` + not `--rebuild` + `nvcc`/`host_compiler` match.
- `nvcc=13.4`, `host_compiler=g++`, arch `[86,89,120]`, `meta.src` `setup.source_hash`, no `nvcc` bundled.
- `maya.py` `nvcc` still needs CUDA runtime libs; my `lib/` bundles `libcudart`/`libcublas`, `$ORIGIN/lib`.
- Not verified live on GPU. `maya-hy4` `MAYA-BUILD.json` `src`, layout verified; `maya.py` end-to-end not run.
- Renames: repo historically `strata-engine-builder`, now `maya-engine-builder`. `mw00/project-maya` untouched.
