#!/bin/bash
[[ -n "$__INSIDE_VM_RUNNER" ]] || { echo "Only call within VM runner!" >&2; return 1; }
## Install Ansible (framework common snippet)

vm_run_script "common-snippets.d/ansible"

# run the example playbook
ansible-playbook -i localhost, -c local "$VM_SCRIPTS_DIR/ansible/playbook.yml"
