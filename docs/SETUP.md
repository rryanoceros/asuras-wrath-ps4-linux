# Setup (what the tester did)

Jailbreaking the PS4 is out of scope. These notes assume a console with GoldHEN loaded and the
PS4 Linux Loader working. Steps marked *untested* are standard Linux practice that was not verified on this image.

## 1. Build the game for the PS4 CPU

1. Clone [asuras-wrath-recomp](https://github.com/PauloUbirajara/asuras-wrath-recomp) with submodules and
   extract your own disc dump into `extracted/` (see that README; `extract-xiso` works).
2. In `CMakeLists.txt` replace `add_compile_options(-mssse3 -mavx2 -mfma)` with
   `add_compile_options(-march=btver2 -mtune=btver2)`.
3. Delete `out/build/linux-amd64-release` and `tools/rexglue/out`, then
   `cmake --preset linux-amd64-release` and `cmake --build out/build/linux-amd64-release -j4`
   (a full build takes about an hour on a small cloud machine).
4. Verify, in the folder with the binaries (the counts must be exactly 0 for the first two files; see
   FINDINGS.md for the known 163 in `librexruntime.so`):

       objdump -d FILE | grep -cE "\bvfn?m(add|sub)[0-9]+|\b(bzhi|mulx|pdep|pext|rorx|sarx|shlx|shrx)\b"
       objdump -d FILE | grep "%ymm" | grep -E "\b(vp[a-z0-9]+|vinserti128|vextracti128|vbroadcasti128|vgather[a-z]+)\b" | grep -vE "\b(vptest|vpermilp[sd]|vperm2f128)\b" | wc -l

5. Package into one folder: `asura_wrath_recomp`, `librexruntime.so`, `librexgpu-xenos.so`,
   `libTracyClient.so` and your `extracted/` folder beside them.

## 2. PS4 Linux

- Loader: [PS4 Linux Loader v25](https://github.com/ps4-linux/ps4-linux-loader/releases/tag/v25) (13.52 support).
- Install to the **internal drive** following the
  [tutorial's internal HDD page](https://dionkill.github.io/ps4-linux-tutorial/internal-installation.html):
  kernel and initramfs in `/data/linux/boot/`, `distro.tar.xz` in `/user/system/boot/`, installer
  `install-linux-hdd.sh` from the rescue shell (needs a keyboard that works there, e.g. a wired one).
- Kernel used: feeRnt 6.15.4-crashnt-4.8.3 (labelled Aeolia/Belize). Distro: a CachyOS-based PS4 image.
- **Aeolia note**: the Belize internal-HDD initramfs' `cryptsetup` line used a Belize `--skip` offset
  that failed on an Aeolia console (CUH-10xx). Removing `--skip` fixed the mount.
- Linux lives in a 25 GB ext4 image `/user/home/linux.img` on the PS4's UFS2 partition, which the init mounts
  **read-write**. **Always shut down with `poweroff` and wait about 40 s**; holding the power button risks
  corrupting the PS4's own partition (assumed from how it is mounted; not tested).

### Getting SSH access

The tester had no working keyboard at the Linux console, got SSH running by an unusual route (changing
the boot initramfs) and did not write the steps down, so that route is not reproduced here. Two
things they did report: a firewall was blocking port 22 at one point, and disabling the firewall
services made SSH reachable (the exact units were not verified). One wireless USB-dongle keyboard did
not type at the Linux console, while a borrowed wired keyboard worked in the rescue shell.

**With a wired USB keyboard it is much simpler** (standard Arch steps, *untested* on this image):

1. After the install, log in at the console with the distro's default account (see the distro's page).
2. Check the network: `ip -br a` (the Ethernet interface should have an address).
3. `systemctl enable --now sshd`
4. If you can't reach port 22 from another machine, look for a firewall:
   `systemctl status ufw firewalld nftables iptables` and disable whichever is active.
5. From your phone or PC: `ssh-copy-id USER@PS4_IP`, then use key login.

A possible keyboard-less lead (*untested*): the Belize internal-HDD initramfs contains `dropbear`, and its
`init` has the hook `#use sshd && setup_sshd` commented out; the in-initramfs SSH server only accepts key
authentication from an `/authorized_keys` file and needs a static address set with kernel arguments.

## 3. Run the game

On the PS4 over SSH, as root (paths from the tester's setup):

1. `mount -o remount,size=6G /dev/shm`
2. Null or real ALSA device: `~/.asoundrc` with `pcm.!default { type hw card 0 device 3 }` for HDMI
   audio, or `type null`.
3. Start X on a spare VT: `xinit /root/xsession.sh -- :0 vt7 -ac` where `xsession.sh` is `exec sleep infinity`.
4. From the folder containing `extracted/`:

       DISPLAY=:0 LD_LIBRARY_PATH=. ./asura_wrath_recomp --render_target_path_vulkan=fbo --vulkan_device=0 \
         --vulkan_dynamic_rendering=false --window_width=1920 --window_height=1080 --log_level=info

   Check `vulkaninfo --summary` first: `--vulkan_device=0` must be the RADV device, not `llvmpipe`.

## 4. Helper scripts

- `scripts/ps4up.sh` (on your phone or PC): `boot` sends the loader and waits for SSH; `ssh`; `grab` copies run logs back.
  Set `ORBIS_IP` and `LINUX_IP` first.
- `scripts/ax.sh` (on the PS4): `info`, `cvars`, `run NAME [flags]`, `stop NAME`, `down` (clean poweroff).
  `LOGLEVEL=debug ./ax.sh run NAME ...` changes the log level; `ENVV="VAR=val"` sets environment variables.
- `scripts/precheck.sh`: run before every `git push`.
