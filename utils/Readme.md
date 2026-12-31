# VM Framework host utilities

This directory contains a couple of utility scripts designed to be ran on the
development machine.

List of scripts and their purpose:

- `zerofree.sh`: uses qemu-nbd to mount the root partition of a virtual disk,
  zeroes all free space then copies the image, thus "compressing it": minimizing
  space taken on the host; requires `root` privileges!
- `run-qemu.sh`: standalone qemu runner for framework-built qcow2 images (no
  packer). Copied next to an image by `<vm>-type = run-qemu` make targets (see
  `lib/gen_run_qemu.mk`); configurable via its header variables, an optional
  `run-qemu.conf` beside it, environment variables or CLI flags.
- `completion/labvm.sh`: bash & zsh completion for the framework's generated
  make targets (via `make -s @targets` / `@vms`) plus a `vm <verb> <vm>`
  wrapper around `make`; source it from your shell rc.

