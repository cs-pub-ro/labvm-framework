# Devcontainer with packer + qemu (Debian-based)

Development container for VSCode users and/or AI agent integration.

Host KVM is passed through with `--device /dev/kvm` (if available, see reqs 
below); `postCreateCommand` prints `KVM: OK` or `KVM: MISSING` accordingly.

Built images land in the host's `~/.cache/packer`, bind-mounted into the
container (see `docker-compose.yml`), so they persist on the host across
container rebuilds. ISOs are read from the host's `~/Downloads/iso`.

## Overriding paths

The defaults need no configuration. To relocate them, export the variables in
your host environment (e.g. `export BASE_ISO_DIR=~/iso` in your shell rc / direnv)
or put them in a gitignored `.devcontainer/.env` file:

```sh
BUILD_DIR=/path/to/packer-builds
BASE_ISO_DIR=/path/to/isos
```

Both the host bind mounts and the container's `BUILD_DIR` / `BASE_ISO_DIR` env
vars follow the override (Docker Compose resolves `$HOME` and the defaults on
the host).

## Host requirements & fixes

- **Linux + Docker (with Compose v2) + `/dev/kvm`** (check with `ls -l /dev/kvm`).
- **WSL2**: works if the kvm module is loaded in WSL (`sudo modprobe kvm_intel`
  or `kvm_amd`); then the `/dev/kvm` device in `docker-compose.yml` picks it up.
- **Mac (Docker Desktop)**: no KVM available — remove the `devices:` entry from
  `docker-compose.yml` (it errors out if `/dev/kvm` is missing) and use TCG
  emulation via `config.local.mk`:
  ```make
  PACKER_ARGS_EXTRA ?= -var qemu_accelerator=tcg
  ```

## Notes

- `make ssh` (port 20022) works from inside the container — qemu forwards it to
  the container's localhost.
