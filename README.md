# Project Maya engine builder (CUDA 13)

GitHub Actions workflow builds `mw00/project-maya` CUDA 13 engines on Ubuntu 24.04 and publishes portable zips on release `v<project-maya version>`. Prebuilt binaries ship with `lib/`, RUNPATH `$ORIGIN/lib`, no host glibc. Nothing hardcodes a repo name. `mw00/project-maya` is unmodified. Targets **sm_86 / sm_89 / sm_120**.

## Use it with mw00/project-maya maya

Download `maya.zip` from Releases. Extract it into `project-maya/build/`.

```bash
cd project-maya
curl -L -o /tmp/maya.zip https://github.com/michauMiau/maya-engine-builder/releases/latest/download/maya.zip
mkdir -p build
unzip -o /tmp/maya.zip -d build
```

You get `build/maya`, `build/lib/`, `build/BUILD.json`, `build/MAYA-BUILD.json`. `build/maya` is a file. `lib/` sits next to it. 

Run `maya.sh` or `maya.py` from a clean `mw00/project-maya` checkout. `maya.py` builds its own engine by default. My inserted engine is used only when `build/maya` exists, `MAYA-BUILD.json` matches, no `--rebuild`. `maya.py` `check_pc` still needs an installed CUDA toolkit `nvcc`. `maya.py` needs a matching `mw00/project-maya` source checkout.

### MAYA-BUILD.json

`MAYA-BUILD.json` ships inside the zip. `maya.py` checks `src`, `archs`, `targets`, `nvcc`, `host_compiler`, not `--rebuild`. `src` is `setup.source_hash(setup.ENGINE_SOURCES)`. `archs` is `[86,89,120]`, `targets` includes `maya`. `maya.py` `check_pc` also needs `nvcc`. `mw00/project-maya` `maya.py` is not in `ENGINE_SOURCES`. Other installed models in `build/` can widen `archs_in_use`.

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
