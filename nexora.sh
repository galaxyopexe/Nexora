#!/usr/bin/env bash
# ╔══════════════════════════════════════════════╗
# ║  NEXORA PRIVATE 🔥  — One-Click Setup        ║
# ╚══════════════════════════════════════════════╝
# Run from GitHub:
#   bash <(curl -fsSL https://raw.githubusercontent.com/galaxyopexe/Nexora/refs/heads/main/nexora.sh)

set -u

# ───────────── Colors ─────────────
R=$'\e[0m'; B=$'\e[1m'; D=$'\e[2m'
RED=$'\e[38;5;203m'; ORG=$'\e[38;5;208m'; YEL=$'\e[38;5;220m'
GRN=$'\e[38;5;78m';  CYN=$'\e[38;5;51m';  PUR=$'\e[38;5;141m'

# ───────────── UI helpers ─────────────
banner() {
  clear
  echo -e "${ORG}"
  cat <<'EOF'
  ███╗   ██╗███████╗██╗  ██╗ ██████╗ ██████╗  █████╗
  ████╗  ██║██╔════╝╚██╗██╔╝██╔═══██╗██╔══██╗██╔══██╗
  ██╔██╗ ██║█████╗   ╚███╔╝ ██║   ██║██████╔╝███████║
  ██║╚██╗██║██╔══╝   ██╔██╗ ██║   ██║██╔══██╗██╔══██║
  ██║ ╚████║███████╗██╔╝ ██╗╚██████╔╝██║  ██║██║  ██║
  ╚═╝  ╚═══╝╚══════╝╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝
EOF
  echo -e "${R}${PUR}${B}              P R I V A T E  🔥${R}"
  echo -e "${D}        one-click installer • modular • clean${R}\n"
}

info() { echo -e "  ${CYN}◆${R} $*"; }
ok()   { echo -e "  ${GRN}✔${R} $*"; }
warn() { echo -e "  ${YEL}▲${R} $*"; }
err()  { echo -e "  ${RED}✘${R} $*"; }

spin() { # spin <pid> <message>
  local pid=$1 msg=$2 f='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏' i=0
  tput civis 2>/dev/null
  while kill -0 "$pid" 2>/dev/null; do
    printf "\r  ${ORG}%s${R} %s" "${f:i++%${#f}:1}" "$msg"
    sleep 0.1
  done
  tput cnorm 2>/dev/null
  printf "\r\033[K"
}

run() { # run "<message>" <command...>  (shows spinner, logs to file)
  local msg=$1; shift
  "$@" >>"$LOG" 2>&1 &
  local pid=$!
  spin "$pid" "$msg"
  wait "$pid"
  local rc=$?
  [ $rc -eq 0 ] && ok "$msg" || err "$msg ${D}(see $LOG)${R}"
  return $rc
}

have() { command -v "$1" >/dev/null 2>&1; }

LOG="${TMPDIR:-/tmp}/nexora-install.log"
: > "$LOG"

# ───────────── Modules ─────────────
# Add a new tool: write install_<name>() and register it in MODULES below.

install_opencode() {
  echo -e "\n${B}${PUR}━━ OpenCode ━━${R}"
  if have opencode; then
    ok "OpenCode already installed ${D}($(opencode --version 2>/dev/null))${R}"
    return 0
  fi
  if have curl; then
    run "Installing OpenCode (official script)" \
      bash -c 'curl -fsSL https://opencode.ai/install | bash' && return 0
  fi
  if have npm; then
    warn "Falling back to npm"
    run "Installing OpenCode via npm" npm install -g opencode-ai && return 0
  fi
  err "Could not install OpenCode. Need curl or npm."
  return 1
}

# name|description|function
MODULES=(
  "OpenCode|AI coding agent for your terminal|install_opencode"
  # "Next Tool|Description|install_nexttool"
)

# ───────────── Menu ─────────────
menu() {
  banner
  echo -e "  ${B}Select what to install:${R}\n"
  local i=1
  for m in "${MODULES[@]}"; do
    IFS='|' read -r name desc _ <<<"$m"
    printf "   ${ORG}[%d]${R} ${B}%-12s${R} ${D}%s${R}\n" "$i" "$name" "$desc"
    ((i++))
  done
  printf "   ${ORG}[A]${R} ${B}%-12s${R} ${D}%s${R}\n" "Install All" "Everything above"
  printf "   ${ORG}[Q]${R} ${B}%-12s${R}\n\n" "Quit"
  read -rp "  ${PUR}➜${R} Choice: " choice
}

run_module() { IFS='|' read -r _ _ fn <<<"$1"; "$fn"; }

main() {
  menu
  case "${choice,,}" in
    q) echo; exit 0 ;;
    a) for m in "${MODULES[@]}"; do run_module "$m"; done ;;
    ''|*[!0-9]*) err "Invalid choice"; exit 1 ;;
    *)
      idx=$((choice-1))
      [ -n "${MODULES[$idx]:-}" ] && run_module "${MODULES[$idx]}" || { err "Invalid choice"; exit 1; }
      ;;
  esac
  echo -e "\n  ${GRN}${B}Done.${R} ${D}Log: $LOG${R}"
  echo -e "  ${D}Restart your terminal if a command isn't found.${R}\n"
}

main
