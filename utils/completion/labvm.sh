# labvm-framework shell completion + `vm` wrapper (works in both bash and zsh)
#
# Usage: source this file from your shell rc, e.g. add to ~/.bashrc or ~/.zshrc:
#
#   source /path/to/labvm-framework/utils/completion/labvm.sh
#
# Provides:
#   vm <verb> <vm> [make args...]   shorthand for `make <vm>[_<verb>]`, e.g.:
#                                     vm build main      -> make main
#                                     vm cleanbuild main -> make main_clean main
#                                     vm edit main       -> make main_edit
#                                     vm clean base      -> make base_clean
#   vm ssh | vm init | vm debug | vm help | vm targets | vm vms   global shortcuts
#
#   TAB completion for `vm` (verbs + VM names) and for `make` (every generated
#   target, e.g. `main_clean`, `full_cloud_compact`, ...).
#
# Target lists are queried from the project's Makefile via the framework's
# `@targets` / `@vms` rules (`make -s @targets`), cached per project directory
# in $TMPDIR and invalidated when Makefile / *.mk files change. Zsh users must
# have the completion system loaded (`autoload -U compinit; compinit`) before
# sourcing this file.

# --- shared helpers (must work in both bash and zsh) -------------------------

# true when the current directory holds a labvm-framework project Makefile
_labvm_in_project() {
  [[ -f Makefile ]] && grep -qsE 'vm_eval_all_rules|framework\.mk' Makefile
}

# true when the cached query output is older than Makefile / *.mk files
_labvm_cache_stale() {
  if [[ -n ${ZSH_VERSION:-} ]]; then setopt localoptions nullglob; fi
  local cf=$1 f
  # */framework.mk mostly matters when developing `labvm-framework`
  for f in Makefile ./*.mk ./framework.mk ../framework.mk; do
    [[ -f $f && $f -nt $cf ]] && return 0
  done
  return 1
}

# cached output of `make -s @<query>` (query = @targets or @vms)
_labvm_make_query() {
  local query=$1 cf out
  cf="${TMPDIR:-/tmp}/labvm-completion-$(printf '%s' "$PWD" | cksum | cut -d' ' -f1)-${query#@}"
  if [[ ! -s $cf ]] || _labvm_cache_stale "$cf"; then
    out=$(make -s "$query" 2>/dev/null) || out=
    printf '%s\n' "$out" > "$cf" 2>/dev/null
  fi
  cat "$cf" 2>/dev/null
}

# verbs supported by the `vm` wrapper, derived from the generated targets:
# `<vm>` -> build, `<vm>_clean` -> clean, `<vm>_vmdk` -> vmdk, ...
_labvm_verbs() {
  local targets vms t vm best s discovered=$'\n' v
  targets=$(_labvm_make_query @targets)
  vms=$(_labvm_make_query @vms)
  while IFS= read -r t; do
    [[ -n $t ]] || continue
    s=
    best=
    # find the VM owning this target (longest prefix match, e.g. full_cloud_clean
    # belongs to full_cloud, not full); an exact VM name means the build verb
    while IFS= read -r vm; do
      [[ -n $vm ]] || continue
      if [[ $t == "$vm" ]]; then
        s=build; best=$vm; break
      fi
      case $t in
        "${vm}_"*)
          if [[ -z $best || ${#vm} -gt ${#best} ]]; then
            best=$vm; s=${t#"${vm}_"}
          fi
          ;;
      esac
    done <<< "$vms"
    [[ -n $s ]] || continue
    case $discovered in
      *$'\n'"$s"$'\n'*) ;;
      *) discovered+="$s"$'\n' ;;
    esac
  done <<< "$targets"
  # canonical order first...
  for v in build cleanbuild clean edit commit vmdk compact zerofree test; do
    if [[ $v == cleanbuild ]]; then
      # synthetic verb: `vm cleanbuild <vm>` -> `make <vm>_clean <vm>`
      case $discovered in
        *$'\n'build$'\n'*) printf '%s\n' "$v" ;;
      esac
    else
      case $discovered in
        *$'\n'"$v"$'\n'*) printf '%s\n' "$v" ;;
      esac
    fi
  done
  # ...then any extra / custom verb suffixes
  while IFS= read -r v; do
    [[ -n $v ]] || continue
    case " build clean cleanbuild edit commit vmdk compact zerofree test " in
      *" $v "*) ;;
      *) printf '%s\n' "$v" ;;
    esac
  done <<< "$discovered"
}

# actions that don't need a VM name
_labvm_global_verbs() {
  printf '%s\n' ssh init debug help targets vms
}

# --- `vm` wrapper ------------------------------------------------------------

vm() {
  local verb=${1:-help}
  case $verb in
    -h|--help|help)
      make @help
      ;;
    ssh|init)
      shift
      make "$verb" "$@"
      ;;
    debug)
      shift
      make @debug "$@"
      ;;
    targets|vms)
      shift
      make "@$verb" "$@"
      ;;
    *)
      if (( $# < 2 )); then
        printf 'usage: vm <verb> <vm> [make args...]\n' >&2
        printf 'verbs: ' >&2
        if _labvm_in_project; then _labvm_verbs | tr '\n' ' ' >&2; fi
        printf '\nglobal: ssh init debug help targets vms\n' >&2
        return 2
      fi
      local name=$2
      shift 2
      case $verb in
        build) make "$name" "$@" ;;
        cleanbuild) make "${name}_clean" "$name" "$@" ;;
        *) make "${name}_${verb}" "$@" ;;
      esac
      ;;
  esac
}

# --- completion registration -------------------------------------------------

if [[ -n ${ZSH_VERSION:-} ]]; then

  _labvm_make_complete() {
    local t
    if ! _labvm_in_project || [[ ${words[CURRENT]} == -* ]]; then
      if type _make >/dev/null 2>&1; then _make; else _files; fi
      return
    fi
    local -a targets
    while IFS= read -r t; do
      if [[ -n $t ]]; then targets+=("$t"); fi
    done <<< "$(_labvm_make_query @targets)"
    _wanted targets expl 'make target' compadd -a targets
  }

  _labvm_vm_complete() {
    local t
    if ! _labvm_in_project; then
      _files
      return
    fi
    if (( CURRENT == 2 )); then
      local -a verbs
      while IFS= read -r t; do
        if [[ -n $t ]]; then verbs+=("$t"); fi
      done <<< "$(_labvm_verbs; _labvm_global_verbs)"
      _wanted verbs expl 'vm action' compadd -a verbs
    elif (( CURRENT == 3 )); then
      case ${words[2]} in
        ssh|init|debug|help|targets|vms) _files; return ;;
      esac
      local -a vms
      while IFS= read -r t; do
        if [[ -n $t ]]; then vms+=("$t"); fi
      done <<< "$(_labvm_make_query @vms)"
      _wanted vms expl 'VM' compadd -a vms
    else
      _files
    fi
  }

  if type compdef >/dev/null 2>&1; then
    compdef _labvm_vm_complete vm
    compdef _labvm_make_complete make
  fi

elif [[ -n ${BASH_VERSION:-} ]]; then

  # NOTE: never `return 124` from a bash completion function! bash treats 124
  # as "retry with the next completions spec", which triggers bash-completion's
  # `_completion_loader`; for unknown commands that installs `_minimal`
  # (filename completion) for the command, permanently replacing ours.
  # Instead, fall back inline: `compopt -o default` enables filename
  # completion for the current invocation only.
  _labvm_fallback_complete() {
    COMPREPLY=()
    compopt -o default 2>/dev/null || true
    return 0
  }

  _labvm_make_complete() {
    local cur=${COMP_WORDS[COMP_CWORD]}
    if ! _labvm_in_project || [[ $cur == -* ]]; then
      # let bash-completion's own `make` completion handle flags, if loaded
      if declare -F _make >/dev/null 2>&1; then
        _make
      else
        _labvm_fallback_complete
      fi
      return 0
    fi
    COMPREPLY=($(compgen -W "$(_labvm_make_query @targets)" -- "$cur"))
    return 0
  }

  _labvm_vm_complete() {
    local cur=${COMP_WORDS[COMP_CWORD]}
    if ! _labvm_in_project; then
      _labvm_fallback_complete
      return 0
    fi
    if [[ $COMP_CWORD -eq 1 ]]; then
      COMPREPLY=($(compgen -W "$(_labvm_verbs; _labvm_global_verbs)" -- "$cur"))
      return 0
    fi
    if [[ $COMP_CWORD -eq 2 ]]; then
      case ${COMP_WORDS[1]} in
        ssh|init|debug|help|targets|vms) ;;
        *)
          COMPREPLY=($(compgen -W "$(_labvm_make_query @vms)" -- "$cur"))
          return 0
          ;;
      esac
    fi
    # remaining make args (e.g. `vm clean base <TAB>`): complete files
    _labvm_fallback_complete
  }

  complete -o bashdefault -o default -F _labvm_vm_complete vm 2>/dev/null
  complete -o bashdefault -o default -F _labvm_make_complete make 2>/dev/null

fi
