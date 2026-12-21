#!/bin/bash
[[ -n "$__INSIDE_VM_RUNNER" ]] || { echo "Only call within VM runner!" >&2; return 1; }
# Installs the Ansible community package (ansible-core + collections).
#
# On Debian/Ubuntu, also installs python3-apt (required by the `apt` module on
# the local host) and sshpass (password auth with older ansible-core releases).
#
# No other dependencies.

# make sure the package manager helpers are available
if ! sh_is_function pkg_install; then
	if [[ -f /etc/debian_version ]]; then
		@import 'debian/packages.sh'
	else
		@import 'arch/packages.sh'
	fi
fi

sh_log_info "Installing Ansible..."

pkg_init_update
if [[ -f /etc/debian_version ]]; then
	pkg_install --no-install-recommends ansible python3-apt sshpass
else
	pkg_install ansible sshpass
fi
