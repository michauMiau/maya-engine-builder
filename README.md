# Project Maya engine builder (CUDA 13)

## If you want me to run the CI, open an issue and tag me, I should see it rather quickly, otherwise wait or fork.


GitHub Actions workflow builds `mw00/project-maya` CUDA 13 engines on Ubuntu 24.04 and publishes portable zips on release `v<project-maya version>`. Prebuilt binaries ship with `lib/`, RUNPATH `$ORIGIN/lib`, no host glibc. Nothing hardcodes a repo name. `mw00/project-maya` is unmodified. Targets **sm_86 / sm_89 / sm_120**.

## Use it with mw00/project-maya maya

Download `maya.zip` from Releases. Extract it into `project-maya/build/`. The binary resolves its CUDA libs from `build/lib` (`$ORIGIN/lib`); those libs ship once in `cuda-libs.zip`, so an engine update only needs the engine zip:

```bash
cd project-maya
mkdir -p build
curl -L -o /tmp/cuda-libs.zip https://github.com/michauMiau/maya-engine-builder/releases/latest/download/cuda-libs.zip
unzip -o /tmp/cuda-libs.zip -d build
curl -L -o /tmp/maya.zip https://github.com/michauMiau/maya-engine-builder/releases/latest/download/maya.zip
unzip -o /tmp/maya.zip -d build
```

`scripts/install-engine.sh <engine> <project-maya-checkout>` does the same: it fetches `cuda-libs.zip` on first install and leaves an existing `build/lib` alone on later updates. Older releases shipped `lib/` inside every engine zip; that still works.

You get `build/maya`, `build/lib/`, `build/BUILD.json`, `build/MAYA-BUILD.json`. `build/maya` is a file. `lib/` sits next to it. 

Run `maya.sh` or `maya.py` from a clean `mw00/project-maya` checkout. `maya.py` builds its own engine by default. My inserted engine is used only when `build/maya` exists, `MAYA-BUILD.json` matches, no `--rebuild`. `maya.py` `check_pc` still needs an installed CUDA toolkit `nvcc`. `maya.py` needs a matching `mw00/project-maya` source checkout.

### MAYA-BUILD.json

`MAYA-BUILD.json` ships inside the zip. `maya.py` checks `src`, `archs`, `targets`, `nvcc`, `host_compiler`, not `--rebuild`. `src` is `setup.source_hash(setup.ENGINE_SOURCES)`. `archs` is `[86,89,120]`, `targets` includes `maya`. `maya.py` `check_pc` also needs `nvcc`. `mw00/project-maya` `maya.py` is not in `ENGINE_SOURCES`. Other installed models in `build/` can widen `archs_in_use`.

**Version pin:** use the checkout the zip was built from — `BUILD.json`'s `source` is the exact `mw00/project-maya` commit (`git -C project-maya checkout <source>`), and `MAYA-BUILD.json`'s `src` is that commit's `setup.source_hash(setup.ENGINE_SOURCES)`. A different checkout changes `src`, so `maya.py build_step` sees a stale stamp and tries to compile the engine instead of using the prebuilt binary. `--setup` then fails without a local CUDA toolkit. Check with `python3 -c 'import setup; print(setup.source_hash(setup.ENGINE_SOURCES))'` against `MAYA-BUILD.json`'s `src`.

## Other engines

`maya-ds4.zip`, `maya-mm3.zip`, `maya-hy4.zip`, `maya-ik2.zip`, `maya-nemochonk.zip`, `maya-qwen4moe.zip`, same layout. Engine list from `maya.ENGINE_TARGETS` minus `maya-ling` (no longer built). Hy4-Flash is `maya-hy4`, separate from `maya`, needs `mw00/project-maya` `tools/hy4/pack_gguf.py`, model `peasantsmith/Hy4-Flash-Maya-GGUF`. 

## No nvcc patcher

`scripts/patch-maya-no-nvcc.py`. Removes only `nvcc is None` in `maya.py` `check_pc`. Safe only with my prebuilt engine + matching `MAYA-BUILD.json`, no `--rebuild`. Does not install `nvcc`. Restore `cp maya.py.bak maya.py`.

```bash
cd project-maya
python3 /path/to/maya-engine-builder/scripts/patch-maya-no-nvcc.py
```

## CI

Workflow `.github/workflows/build-maya-engine.yml`. Rebuilds only when `mw00/project-maya` `MAYA_REF` (default `main`) moves or `force` set. `.engine-build-state`. Repo-aware cache. `MAYA_ARCHES` `86;89;120`. No secrets. Release `v1.2.0`, `mw00/project-maya` v1.2.0. Not verified on GPU. 

Renamed `strata-engine-builder` to `maya-engine-builder`. 
