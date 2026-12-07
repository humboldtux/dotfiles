# ─────────────────────────────
# Guard : shell interactif uniquement
# ─────────────────────────────
# Plus fiable que PS1 (best practice moderne)
[[ $- != *i* ]] && return

# ─────────────────────────────
# Helpers
# ─────────────────────────────

# Ajout au PATH sans duplication
add_to_path() {
  case ":$PATH:" in
  *":$1:"*) ;;
  *) PATH="$1:$PATH" ;;
  esac
}

# ─────────────────────────────
# Variables d’environnement
# ─────────────────────────────
export EDITOR="nvim"
export SUDO_EDITOR="$EDITOR"
export BAT_THEME="Nord"

# Historique
shopt -s histappend
export HISTCONTROL=ignoreboth
export HISTSIZE=10000
export HISTFILESIZE="$HISTSIZE"

# Go
export GOPATH="$HOME/dev"

# ─────────────────────────────
# PATH
# ─────────────────────────────
add_to_path "$HOME/.local/bin"
add_to_path "$HOME/.local/binaries"
add_to_path "$HOME/bin"
add_to_path "$GOPATH/bin"
add_to_path "$HOME/dev/src/github.com/humboldtux/scripts"
add_to_path "$HOME/dev/src/github.com/humboldtux/scripts-priv"

# Cargo
if [ -f "$HOME/.cargo/env" ]; then
  source "$HOME/.cargo/env"
else
  add_to_path "$HOME/.cargo/bin"
fi

export PATH

# ─────────────────────────────
# SSH Agent (robuste)
# ─────────────────────────────
export SSH_ENV="$HOME/.ssh/agent.env"

if [ -f "$SSH_ENV" ]; then
  source "$SSH_ENV" >/dev/null
fi

if ! pgrep -u "$USER" ssh-agent >/dev/null; then
  ssh-agent >"$SSH_ENV"
  source "$SSH_ENV" >/dev/null
fi

# ─────────────────────────────
# Environnements externes
# ─────────────────────────────
[ -f "$HOME/.govc_env" ] && source "$HOME/.govc_env"

# ─────────────────────────────
# Bash completion (safe load)
# ─────────────────────────────
if [[ -f /usr/share/bash-completion/bash_completion && -z ${BASH_COMPLETION_VERSINFO:-} ]]; then
  source /usr/share/bash-completion/bash_completion
fi

# ─────────────────────────────
# Complétions spécifiques
# Et outils interactifs
# ─────────────────────────────
eval "$(direnv hook bash)"
eval "$(fzf --bash)"
eval "$(starship init bash)"
eval "$(zellij setup --generate-completion bash)"
eval "$(zoxide init bash)"

# Synchronisation immédiate de l'historique
PROMPT_COMMAND="${PROMPT_COMMAND:+$PROMPT_COMMAND; }history -a; history -n"

# navi
if [ -x "$(command -v navi)" ]; then
  eval "$(navi widget bash)"
  export NAVI_PATH="$HOME/dev/src/github.com/humboldtux/cheats-priv:$HOME/dev/src/github.com/humboldtux/cheats:$HOME/.local/share/navi/cheats"
fi

# ─────────────────────────────
# Aliases & fonctions utilisateur
# ─────────────────────────────
[ -f "$HOME/.bash_aliases" ] && source "$HOME/.bash_aliases"
[ -f "$HOME/.bash_functions" ] && source "$HOME/.bash_functions"

# ─────────────────────────────
# Extensions locales (optionnel)
# ─────────────────────────────
if [ -d "$HOME/.bashrc.d" ]; then
  shopt -s nullglob
  for file in "$HOME"/.bashrc.d/*.sh; do
    [ -r "$file" ] && source "$file"
  done
  shopt -u nullglob
fi

# ─────────────────────────────
# Fonctions perso
# ─────────────────────────────
fzf_zoxide_cd() {
  local dir
  dir=$(zoxide query -l | fzf --height 40% --reverse) && cd "$dir"
}

# Nouvelle session Zellij nommée <hostname>-<lettre libre> (A, B, C, …) :
# t1f0-fab-12-A, t1f0-fab-12-B, … Passe au-dessus des noms déjà pris,
# y compris les sessions EXITED persistées (évite la résurrection
# accidentelle d'une homonyme). Lettre libérée si la session est supprimée.
znew() {
  local host="${HOSTNAME%%.*}" name letter
  for letter in A B C D E F G H I J K L M N O P Q R S T U V W X Y Z; do
    name="${host}-${letter}"
    if ! zellij list-sessions 2>/dev/null | awk '{print $1}' | grep -qx "$name"; then
      zellij attach --create "$name"
      return
    fi
  done
  echo "znew: aucune lettre libre (A-Z)" >&2
  return 1
}

bind -x '"\C-f": fzf_zoxide_cd'
# Sources conditionnelles : ces fichiers n'existent pas sur toutes les
# machines partageant ce dotfile (yadm).
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
[ -f "$HOME/.config/laravel-cli/env.sh" ] && . "$HOME/.config/laravel-cli/env.sh"

# Node >= 21 (builds officiels, ex: ~/.local/bin/node v22) utilise le store
# de CAs Mozilla embarque dans le binaire et ignore /etc/ssl/certs : sans ce
# flag, les processes node du shell ne verifient pas la CA interne IUT
# (cert ai-cent-01.campus.unice.fr). Incident 2026-12-05/06 —
# notes/2026-12-06-audit-parc-node-use-system-ca.md (services user :
# ~/.config/environment.d/10-node-system-ca.conf).
export NODE_USE_SYSTEM_CA=1
