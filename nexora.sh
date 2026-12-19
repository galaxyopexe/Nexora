#!/usr/bin/env bash
# ╔══════════════════════════════════════════════╗
# ║  NEXORA PRIVATE 🔥  — Setup                  ║
# ╚══════════════════════════════════════════════╝
# bash <(curl -fsSL https://raw.githubusercontent.com/YOUR_USER/YOUR_REPO/main/nexora.sh)

set -u

R=$'\e[0m'; B=$'\e[1m'; D=$'\e[2m'
RED=$'\e[38;5;203m'; ORG=$'\e[38;5;208m'; YEL=$'\e[38;5;220m'
GRN=$'\e[38;5;78m';  CYN=$'\e[38;5;51m';  PUR=$'\e[38;5;141m'

banner() {
  clear
  echo -e "${ORG}"
  cat <<'EOT'
  ███╗   ██╗███████╗██╗  ██╗ ██████╗ ██████╗  █████╗
  ████╗  ██║██╔════╝╚██╗██╔╝██╔═══██╗██╔══██╗██╔══██╗
  ██╔██╗ ██║█████╗   ╚███╔╝ ██║   ██║██████╔╝███████║
  ██║╚██╗██║██╔══╝   ██╔██╗ ██║   ██║██╔══██╗██╔══██║
  ██║ ╚████║███████╗██╔╝ ██╗╚██████╔╝██║  ██║██║  ██║
  ╚═╝  ╚═══╝╚══════╝╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝
EOT
  echo -e "${R}${PUR}${B}              P R I V A T E  🔥${R}"
  echo -e "${D}        install • remove • clean${R}\n"
}

info() { echo -e "  ${CYN}◆${R} $*"; }
ok()   { echo -e "  ${GRN}✔${R} $*"; }
warn() { echo -e "  ${YEL}▲${R} $*"; }
err()  { echo -e "  ${RED}✘${R} $*"; }
have() { command -v "$1" >/dev/null 2>&1; }

LOG="${TMPDIR:-/tmp}/nexora-install.log"
: > "$LOG"

SUDO=""; [ "$(id -u)" -ne 0 ] && have sudo && SUDO="sudo"

spin() {
  local pid=$1 msg=$2 f='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏' i=0
  tput civis 2>/dev/null
  while kill -0 "$pid" 2>/dev/null; do
    printf "\r  ${ORG}%s${R} %s" "${f:i++%${#f}:1}" "$msg"; sleep 0.1
  done
  tput cnorm 2>/dev/null; printf "\r\033[K"
}

run() {
  local msg=$1; shift
  "$@" >>"$LOG" 2>&1 &
  local pid=$!
  spin "$pid" "$msg"; wait "$pid"; local rc=$?
  [ $rc -eq 0 ] && ok "$msg" || err "$msg ${D}(see $LOG)${R}"
  return $rc
}

clean_log() { sed -i 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r/\n/g' "$LOG" 2>/dev/null; }

expose_bin() { # expose_bin <name> <dir>
  local name=$1 dir=$2
  export PATH="$dir:$PATH"
  if [ -x "$dir/$name" ]; then
    for t in /usr/local/bin "$HOME/.local/bin"; do
      mkdir -p "$t" 2>/dev/null
      [ -w "$t" ] && ln -sf "$dir/$name" "$t/$name" 2>/dev/null && break
    done
  fi
}

# ───────────── Modules ─────────────
# Each tool needs:  is_<name>   install_<name>   remove_<name>
is_opencode() { have opencode || [ -x "$HOME/.opencode/bin/opencode" ]; }

install_opencode() {
  if is_opencode; then ok "OpenCode already installed"; return 0; fi
  have curl && run "Installing OpenCode" bash -c 'curl -fsSL https://opencode.ai/install | bash'
  if ! is_opencode && have npm; then
    warn "Trying npm"; run "Installing OpenCode (npm)" npm install -g opencode-ai
  fi
  expose_bin opencode "$HOME/.opencode/bin"
  if is_opencode; then ok "OpenCode ready ${D}($(opencode --version 2>/dev/null))${R}"
  else err "OpenCode install failed"; return 1; fi
}

remove_opencode() {
  have npm && npm ls -g opencode-ai >/dev/null 2>&1 && run "npm uninstall opencode" npm uninstall -g opencode-ai
  run "Deleting OpenCode files" bash -c '
    rm -rf "$HOME/.opencode"
    rm -f /usr/local/bin/opencode "$HOME/.local/bin/opencode" 2>/dev/null
    for f in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.profile"; do
      [ -f "$f" ] && sed -i "/\.opencode\/bin/d; /^# opencode$/d" "$f"
    done'
  hash -r 2>/dev/null
  ok "OpenCode removed"
}

# name|description|key   (add new tools here)
MODULES=(
  "OpenCode|AI coding agent|opencode"
)

# ───────────── Tool screen ─────────────
tool_screen() { # tool_screen <name> <desc> <key>
  local name=$1 desc=$2 key=$3
  banner
  echo -e "  ${B}${PUR}$name${R} ${D}- $desc${R}\n"
  if "is_$key"; then
    ok "$name is already installed on your system."
    echo -e "\n   ${ORG}[1]${R} Delete it"
    echo -e "   ${ORG}[2]${R} Reinstall it"
    echo -e "   ${ORG}[B]${R} Back\n"
    read -rp "  ${PUR}➜${R} Choice: " c
    case "${c,,}" in
      1) "remove_$key" ;;
      2) "remove_$key"; "install_$key" ;;
      *) return 2 ;;
    esac
  else
    warn "$name is not installed on your system."
    echo -e "\n   ${ORG}[1]${R} Install it with Nexora"
    echo -e "   ${ORG}[B]${R} Back\n"
    read -rp "  ${PUR}➜${R} Choice: " c
    case "${c,,}" in
      1) "install_$key" ;;
      *) return 2 ;;
    esac
  fi
  return 0
}

# ───────────── Main ─────────────
main() {
  while true; do
    banner
    echo -e "  ${B}Select a tool:${R}\n"
    local i=1
    for m in "${MODULES[@]}"; do
      IFS='|' read -r name desc key <<<"$m"
      st="${D}not installed${R}"; "is_$key" && st="${GRN}installed${R}"
      printf "   ${ORG}[%d]${R} ${B}%-12s${R} ${D}%-22s${R} %s\n" "$i" "$name" "$desc" "$st"
      ((i++))
    done
    printf "   ${ORG}[Q]${R} Quit\n\n"
    read -rp "  ${PUR}➜${R} Choice: " opt
    case "${opt,,}" in
      q) exit 0 ;;
      ''|*[!0-9]*) continue ;;
    esac
    m="${MODULES[$((opt-1))]:-}"; [ -z "$m" ] && continue
    IFS='|' read -r name desc key <<<"$m"
    tool_screen "$name" "$desc" "$key"
    if [ $? -eq 0 ]; then
      clean_log
      echo -e "\n  ${GRN}${B}Done 🔥${R} ${D}Log: $LOG${R}"
      echo -e "  ${CYN}◆${R} Opening fresh shell, no need to source anything...\n"
      sleep 1; exec "${SHELL:-/bin/bash}" -l
    fi
  done
}

main
