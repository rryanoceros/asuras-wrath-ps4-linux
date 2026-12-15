# Asura's Wrath on PS4 (PS4-Linux): notes, scripts and open problems

An experiment: run the [ReXGlue](https://github.com/rexglue/rexglue-sdk) static recompilation of
Asura's Wrath (Xbox 360) as a **native x86-64 Linux build on a PS4 booted into PS4-Linux**.
This is not an emulator and not a native PS4 (.pkg) port.

**This repository contains notes, helper scripts and findings only.** It contains no game files,
no recompiled code and no console keys. You need your own legally obtained copy of the game.
The recompilation itself comes from the public project
[PauloUbirajara/asuras-wrath-recomp](https://github.com/PauloUbirajara/asuras-wrath-recomp).

## Status (November 2026, one tester)

| Works | Does not work yet |
| --- | --- |
| Build for the PS4's Jaguar CPU (no AVX2/FMA3/BMI2) | **3D scenes never appear after starting a new game** |
| Boots to the start menu, 2D HUD, HDMI audio, DualShock 4 | Intermittent crash (SIGABRT) once on pressing Start |
| Menu flashing fixed with `--vulkan_dynamic_rendering=false` (one run) | Unexplained `amdgpu` VM faults (hundreds per run) |
| Vulkan on the PS4 GPU (RADV, Liverpool/GFX7) | Performance not measured |

Details: [docs/FINDINGS.md](docs/FINDINGS.md). How it was set up: [docs/SETUP.md](docs/SETUP.md).

Tested on: fat PS4 CUH-1008A (Aeolia), firmware 13.52, GoldHEN v2.4b18.12, PS4 Linux Loader v25,
kernel feeRnt 6.15.4-crashnt-4.8.3, Mesa 25.1.0-devel (git), `RADV LIVERPOOL`.

## How you can help

The most useful things, roughly in order:

1. **Find why the 3D scene doesn't render** on the `fbo` render path. Leads are in FINDINGS.md.
   Vulkan validation layers, a RenderDoc-style capture or a second GPU generation to compare would help.
2. **Test on other PS4 models** (Slim, Pro) and firmware versions, and report what differs.
3. **Explain the `amdgpu` GPU page faults** (addresses are `page << 12`).
4. **Resolve the intermittent crash** (`free(): invalid pointer` inside `librexruntime.so`).
5. Improve the docs and scripts, and measure performance.

Please read [CONTRIBUTING.md](CONTRIBUTING.md) first: never post game files.

## Legal

Not affiliated with or endorsed by Capcom, Sony, Microsoft or anyone else. "Asura's Wrath",
"PlayStation" and "Xbox 360" are trademarks of their owners. Nothing here helps you obtain games or
bypass copy protection, and no copyrighted game data may be added to this repository. The
recompiled code is generated locally from your own dump and must never be shared. Jailbreaking the
PS4 is outside the scope of this repository.

## Credits and license

See [docs/CREDITS.md](docs/CREDITS.md). The code and docs in this repository are under the BSD
3-Clause license ([LICENSE](LICENSE)), the same license as ReXGlue.
