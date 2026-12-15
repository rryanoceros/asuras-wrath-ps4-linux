# Contributing

- **Never** attach or link game files, disc images, `default.xex`, `.xxx/.tfc/.bik` data, shader
  caches, console keys, kernel/initramfs images or recompiled (`generated/`) code. Issues or pull
  requests containing them will be closed and deleted.
- Run `scripts/precheck.sh` before every push; it blocks the obvious mistakes.
- A good bug report: PS4 model and firmware, kernel and Mesa versions, the exact command line, one
  changed setting per run, what you saw on screen, and the log lines around the first error
  (`./ax.sh stop NAME` collects them). Say which findings you verified and which you assume.
- One variable per experiment. Note what you did not verify.
- Be respectful. This is a hobby project on hardware nobody officially supports.
