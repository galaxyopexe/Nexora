#!/usr/bin/env bash
# ╔══════════════════════════════════════════════╗
# ║  NEXORA PRIVATE 🔥  — Setup                  ║
# ╚══════════════════════════════════════════════╝
# bash <(curl -fsSL https://raw.githubusercontent.com/galaxyopexe/Nexora/refs/heads/main/nexora.sh)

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

# ───────────── Package manager (for any package name) ─────────────
pm_install() {
  local p=$1
  if   have apt-get; then run "apt install $p" $SUDO apt-get install -y "$p"
  elif have dnf;     then run "dnf install $p" $SUDO dnf install -y "$p"
  elif have pacman;  then run "pacman install $p" $SUDO pacman -S --noconfirm "$p"
  elif have brew;    then run "brew install $p" brew install "$p"
  elif have apk;     then run "apk add $p" $SUDO apk add "$p"
  else err "No package manager found"; return 1; fi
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

# ───────────── Option 1: Install by package name ─────────────
do_install() {
  echo -e "\n${B}${PUR}━━ Install package ━━${R}"
  echo -e "  ${D}Known: $(for m in "${MODULES[@]}"; do IFS='|' read -r n _ _ <<<"$m"; printf '%s ' "${n,,}"; done)${R}"
  echo -e "  ${D}Or type any package name (apt / dnf / pacman / brew)${R}\n"
  read -rp "  ${PUR}➜${R} Package name: " pkg
  pkg="${pkg,,}"; [ -z "$pkg" ] && { err "No name given"; return 1; }
  if declare -F "install_$pkg" >/dev/null; then "install_$pkg"
  else pm_install "$pkg"; fi
}

# ───────────── Option 2: Delete (auto detect) ─────────────
do_delete() {
  echo -e "\n${B}${PUR}━━ Delete / Remove ━━${R}"
  echo -e "  ${D}Scanning your system...${R}\n"
  local i=1 found=() keys=()
  for m in "${MODULES[@]}"; do
    IFS='|' read -r name _ key <<<"$m"
    if "is_$key"; then
      printf "   ${ORG}[%d]${R} %-12s ${GRN}installed${R}\n" "$i" "$name"
      found+=("$name"); keys+=("$key"); ((i++))
    else
      printf "   ${D}[-] %-12s not installed${R}\n" "$name"
    fi
  done
  if [ ${#keys[@]} -eq 0 ]; then warn "Nothing to delete."; return 0; fi
  printf "   ${ORG}[A]${R} Delete all installed\n\n"
  read -rp "  ${PUR}➜${R} Choice: " c
  case "${c,,}" in
    a) for k in "${keys[@]}"; do "remove_$k"; done ;;
    ''|*[!0-9]*) err "Invalid choice" ;;
    *) [ -n "${keys[$((c-1))]:-}" ] && "remove_${keys[$((c-1))]}" || err "Invalid choice" ;;
  esac
}

# ───────────── Main ─────────────
main() {
  banner
  echo -e "  ${B}What do you want to do?${R}\n"
  echo -e "   ${ORG}[1]${R} ${B}Install${R}  ${D}type package name${R}"
  echo -e "   ${ORG}[2]${R} ${B}Delete${R}   ${D}auto detect installed / not installed${R}"
  echo -e "   ${ORG}[Q]${R} Quit\n"
  read -rp "  ${PUR}➜${R} Choice: " opt
  case "${opt,,}" in
    1) do_install; clean_log
       echo -e "\n  ${GRN}${B}Done 🔥${R} ${D}Log: $LOG${R}"
       echo -e "  ${CYN}◆${R} Opening fresh shell, no need to source anything...\n"
       sleep 1; exec "${SHELL:-/bin/bash}" -l ;;
    2) do_delete; clean_log
       echo -e "\n  ${GRN}${B}Done 🔥${R}\n"
       exec "${SHELL:-/bin/bash}" -l ;;
    *) exit 0 ;;
  esac
}

main
