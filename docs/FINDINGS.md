# Findings

Every item says how it was established. **Observed** means printed output was seen by the tester.
**Reported** means it came from an AI-assistant summary and was not independently checked.
**Assumed** means reasoning only.

## 1. CPU: build for the PS4's Jaguar cores (observed)

The PS4 CPU has SSE4.2 and 128-bit AVX but no AVX2, FMA3 or BMI2. In
`asuras-wrath-recomp` (SDK `tools/rexglue` pinned at commit `38b40e7`), `CMakeLists.txt` line 22 was:

    add_compile_options(-mssse3 -mavx2 -mfma)      # inside if(CMAKE_SYSTEM_PROCESSOR MATCHES "x86_64|AMD64")

and `generated/rexglue.cmake` line 11 adds the SDK with `add_subdirectory` after it, so the flags also
reached the runtime. Changing it to `-march=btver2 -mtune=btver2` and rebuilding (preset
`linux-amd64-release`, 1127 build steps, 0 errors) gave these `objdump -d` counts
(FMA/BMI2, AVX2-style 256-bit integer ops):

| File | Before | After |
| --- | --- | --- |
| `asura_wrath_recomp` | 32,915 / 2,782 | 0 / 0 |
| `librexruntime.so` | 935 / 13,643 | 0 / 163 |
| `librexgpu-xenos.so`, `libTracyClient.so` | not measured | 0 / 0 |

The remaining 163 are in SDL3's `Blit8888to8888Pixel*AVX2` functions. In the SDL source they are
marked `SDL_TARGETING("avx2")` and only returned inside `if (SDL_HasAVX2())`, so they should never run
on a PS4 (assumed from reading the source, not tested on hardware).

Library requirements of the binaries: glibc 2.38, `GLIBCXX_3.4.32`, libX11, libxcb, libwayland-client.
SDL3 is built in statically with only the **x11 and wayland** video drivers (no KMSDRM, no dummy driver).

## 2. Runtime behaviour found in a headless test (observed, no GPU, only `default.xex`)

- The runtime creates a **4,831,842,304-byte shared-memory file** (`xenia_memory_*`) in `/dev/shm`.
  With a 64 MB `/dev/shm` it dies with a bus error; only about 49 MB was actually used. Remount larger.
- It needs a working audio device. Without one: `SDL_InitSubSystem(SDL_INIT_AUDIO) failed`, then
  `[FATAL] Call to invalid or unregistered function at guest address 0x829C9B88`. A null ALSA device
  (`pcm.!default { type null }` in `~/.asoundrc`) removed the crash, so it was audio and **not** a missing
  function hint in `funcs.toml`.
- Without the disc files it fails opening `D:\BCGame\...` and then reads guest address 0.
- `--headless` does not skip SDL video initialisation.

## 3. PS4 results

Setup: [SETUP.md](SETUP.md). All as printed by the tester unless marked.

- **Vulkan** (observed): instance 1.4.321; GPU 0 `AMD Radeon Graphics (RADV LIVERPOOL (LLVM 19.1.7))`,
  apiVersion 1.3.305, Mesa 25.1.0-devel (git); GPU 1 is `llvmpipe` (software, avoid). `fragmentStoresAndAtomics`,
  `vertexPipelineStoresAndAtomics`, `geometryShader` and `fillModeNonSolid` are true. **No fragment shader
  interlock** extension was listed, so `--render_target_path_vulkan=fsi` (what the upstream README
  recommends) is not possible; `fbo` is the only path. (RADV's interlock support was merged for Mesa 23.2
  for Vega-and-newer hardware.)
- **Display** (observed working, reported details): bare Xorg on `:0` vt7 started with `xinit`, modesetting with glamor.
- **Audio**: real game audio through Liverpool HDMI (`hw:0,3`) (reported by the tester as heard on the TV).
- **Input**: wired DualShock 4 works as a gamepad. Button prompts show Xbox glyphs because it is the Xbox 360
  version (not a bug); SDL maps Cross/Circle/Square/Triangle to A/B/X/Y.
- **Menu flashing**: present on the baseline `fbo` run and with `--vulkan_async_skip_incomplete_frames=false`
  at 1080p. With `--vulkan_dynamic_rendering=false` added it stopped (one run, repeat before trusting).
- **Missing 3D scenes**: after starting a new game only the credits and the "which controls" tutorial
  screen appear; 3D scenes never do. The 2D HUD is intact. Run 3 produced 328 `amdgpu` fault lines.
- **Crash**: one baseline run ended with SIGABRT `free(): invalid pointer` right after pressing Start (core
  caller inside `librexruntime.so`, not resolved to a function); the next run did not crash. Cause unknown.
- **Run 3 flags**: `--render_target_path_vulkan=fbo --vulkan_device=0 --vulkan_async_skip_incomplete_frames=false
  --window_width=1920 --window_height=1080 --vulkan_dynamic_rendering=false --log_level=info`.

### Failed file opens in the run 3 log (observed; the log was filtered to errors, so successful opens are not shown)

`[NtCreateFile] FAILED -> 0xc000000f` for: `UPDATE:\` (no device), `D:\BCGame\Config\BCGTOC.INI`,
`D:\BCGame\BCGTOC.INI`, `D:\Binaries\EpicInternal.txt`, several `D:\BCGame\Movies\*.txt`,
`D:\BCGame\CookedXbox360\{Textures,CharTextures,Lighting}.xxx`, `D:\TitleMenu_Bg00`, `D:\AW_S000_A000`
and **`D:\BCGame\Movies\.bik` (an empty movie name, twice)**.

Checked on the extracted disc: the three `.xxx` names do not exist, but `Textures.tfc`, `CharTextures.tfc`
and `Lighting.tfc` do, with the exact sizes listed in `Xbox360TOC.txt`. So those three opens are probably
harmless package-name probes (assumed). `BCGame/Movies/AW_S000_A000.bik` and `TitleMenu_Bg00-03.bik` exist.
Also unexplained: the ISO listing shows 2,211 `.xxx` files but the extracted folder has 2,197.

## 4. Open questions / leads

1. **Why no 3D scene?** Candidates, none confirmed:
   - Movie or cutscene path: the empty `.bik` name and the failed `D:\AW_S000_A000` open.
   - A render-target resolve problem on the `fbo` path; ReXGlue issue
     [#508](https://github.com/rexglue/rexglue-sdk/issues/508) (open, no PR) describes the color resolve
     reading a depth target and giving a black front buffer, found on a different game and GPU.
   - Pipeline or shader creation problems on a GFX7 driver.
   - The 14 `.xxx` files that may not have been extracted.
2. **The `amdgpu` VM faults**: a fault at `page N` is the GPU virtual address `N << 12`
   (e.g. page 1329804 = 0x144A8C000). Cause unknown; the 3D defect may or may not be related.
3. **The intermittent SIGABRT** on pressing Start.
4. **Performance** has not been measured.
5. Does the SDK's `fbo` code path differ between commit `38b40e7` and current `main`? Test a newer SDK.

## 5. Experiment discipline

Change one flag per run, name each run, keep 60-second runs at `--log_level=info` (the trace level floods
the PS4's slow HDD), and save `dmesg` since the run started. `scripts/ax.sh` does this.
