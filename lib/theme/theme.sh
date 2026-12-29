#!/usr/bin/env bash
# hsapporo theme — sistema de temas.
#
#   hsapporo theme list                        temas disponíveis (* = atual)
#   hsapporo theme current                     nome do tema atual
#   hsapporo theme show [tema]                 paleta resolvida (chave<TAB>valor)
#   hsapporo theme apps                        apps suportados, destino e se está habilitado
#   hsapporo theme render <app> [tema]         renderiza um app na saída padrão
#   hsapporo theme set <tema> [--dry-run]      gera e aplica o tema nos apps habilitados
#        --dry-run   gera tudo (inclusive apps desabilitados) só em ~/.cache/hokkaido_sapporo/next/
#        --app X     só este app (repetível); ignora a lista de habilitados
#        --force     sobrescreve destino que não tenha o cabeçalho do hokkaido_sapporo
#        --no-apply  grava os arquivos mas não recarrega os apps (também: HSAPPORO_NO_APPLY=1)
#   hsapporo theme from-image <imagem> [--name N] [--mode dark|light|auto] [--type esquema]
#                             [--index 0-4] [--stdout] [--force] [--set]
#        gera ~/.config/hokkaido_sapporo/themes/<nome>/colors.toml via matugen; --set já aplica
#   hsapporo theme from-nvim [--dry-run] [--force] [--only a,b] [--list]
#        cria um tema por colorscheme do Neovim instalado pelo Themify (nvim = original)
#   hsapporo theme tmux-official [--list] [--dry-run]
#        usa a barra oficial de tmux do tema quando existe (rose-pine, catppuccin, tokyonight, nightfox…)
#
# Habilitar apps: ~/.config/hokkaido_sapporo/hokkaido_sapporo.toml
#   theme = "tokyo-night"
#   [apps]
#   enabled = ["ghostty", "kitty", "tmux"]
set -euo pipefail

ROOT="${HOKKAIDO_SAPPORO_PATH:?}"
LIB="$ROOT/lib/theme"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"

CONFIG_DIR="$CONFIG_HOME/hokkaido_sapporo"
CONFIG_FILE="$CONFIG_DIR/hokkaido_sapporo.toml"
USER_THEMES="$CONFIG_DIR/themes"
USER_TEMPLATES="$CONFIG_DIR/templates"
BUILTIN_THEMES="$ROOT/themes"
STATE_DIR="$STATE_HOME/hokkaido_sapporo/theme"
MANIFEST="$STATE_DIR/manifest.tsv"
STAGING="$CACHE_HOME/hokkaido_sapporo/next"
LOCK="$CACHE_HOME/hokkaido_sapporo/theme.lock"
MARKER="gerado pelo hokkaido_sapporo — não editar"

die() { echo "hsapporo theme: $*" >&2; exit 1; }
info() { echo "$*" >&2; }

usage() { awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "${BASH_SOURCE[0]}"; }

expand_home() { local p="$1"; [[ $p == "~/"* ]] && p="$HOME/${p#\~/}"; printf '%s' "$p"; }

# ── config ───────────────────────────────────────────────────────────────────
config_theme() {
  [[ -f $CONFIG_FILE ]] || return 0
  awk -F= '/^\[/{exit} $1 ~ /^[[:space:]]*theme[[:space:]]*$/ { v=$2; gsub(/^[[:space:]]*"|"[[:space:]]*(#.*)?$/, "", v); print v; exit }' "$CONFIG_FILE"
}

config_enabled_apps() {
  [[ -f $CONFIG_FILE ]] || return 0
  awk '
    /^\[/ { section = $0; next }
    section == "[apps]" && /^[[:space:]]*enabled[[:space:]]*=/ { grab = 1 }
    grab { line = line $0; if ($0 ~ /\]/) { grab = 0; done = 1 } }
    END {
      if (!done) exit
      sub(/^[^[]*\[/, "", line); sub(/\].*$/, "", line)
      n = split(line, a, ",")
      for (i = 1; i <= n; i++) { v = a[i]; gsub(/[[:space:]"]/, "", v); if (v != "") print v }
    }' "$CONFIG_FILE"
}

# grava `theme = "<nome>"` no config (cria o arquivo se não existir)
config_set_theme() {
  local name="$1" tmp
  mkdir -p "$CONFIG_DIR"
  if [[ ! -f $CONFIG_FILE ]]; then
    printf '# Config do hokkaido_sapporo\ntheme = "%s"\n\n[apps]\n# apps que recebem o tema (veja: hsapporo theme apps)\nenabled = []\n' "$name" >"$CONFIG_FILE"
    return
  fi
  tmp=$(mktemp "$CONFIG_FILE.XXXXXX")
  if grep -q '^[[:space:]]*theme[[:space:]]*=' "$CONFIG_FILE"; then
    sed "0,/^[[:space:]]*theme[[:space:]]*=.*/s//theme = \"$name\"/" "$CONFIG_FILE" >"$tmp"
  else
    { printf 'theme = "%s"\n' "$name"; cat "$CONFIG_FILE"; } >"$tmp"
  fi
  mv "$tmp" "$CONFIG_FILE"
}

# ── temas ────────────────────────────────────────────────────────────────────
theme_dir() {
  local name="$1"
  [[ $name =~ ^[a-z0-9][a-z0-9_-]*$ ]] || die "nome de tema inválido: $name"
  if [[ -f $USER_THEMES/$name/colors.toml ]]; then printf '%s' "$USER_THEMES/$name"
  elif [[ -f $BUILTIN_THEMES/$name/colors.toml ]]; then printf '%s' "$BUILTIN_THEMES/$name"
  else die "tema não encontrado: $name (veja: hsapporo theme list)"
  fi
}

all_themes() {
  { ls -1 "$USER_THEMES" 2>/dev/null || true; ls -1 "$BUILTIN_THEMES" 2>/dev/null || true; } | sort -u | while read -r t; do
    if [[ -f $USER_THEMES/$t/colors.toml || -f $BUILTIN_THEMES/$t/colors.toml ]]; then echo "$t"; fi
  done
}

# paleta resolvida + metadados (theme_name)
palette_for() {
  local name="$1" dir args=()
  dir=$(theme_dir "$name")
  [[ -f $dir/light.mode ]] && args=(-v light_mode_file=1)
  awk -f "$LIB/palette.awk" "${args[@]}" "$dir/colors.toml"
  printf 'theme_name\t%s\n' "$name"
}

# ── apps ─────────────────────────────────────────────────────────────────────
# imprime "app<TAB>template<TAB>destino<TAB>comentário<TAB>descrição"
targets() { grep -v '^#' "$LIB/targets.tsv" | grep -v '^[[:space:]]*$'; }

target_field() { # app campo(2..5)
  targets | awk -F'\t' -v a="$1" -v f="$2" '$1 == a { print $f; found = 1 } END { exit !found }'
}

template_path() {
  local tpl="$1"
  if [[ -f $USER_TEMPLATES/$tpl ]]; then printf '%s' "$USER_TEMPLATES/$tpl"
  else printf '%s' "$ROOT/templates/$tpl"
  fi
}

header_for() {
  local prefix="$1" theme="$2"
  case "$prefix" in
    -) ;;
    "/*") printf '/* %s · tema: %s */\n' "$MARKER" "$theme" ;;
    *) printf '%s %s · tema: %s\n' "$prefix" "$MARKER" "$theme" ;;
  esac
}

# renderiza um app (com cabeçalho) na saída padrão; falha se sobrar token
render_app() {
  local app="$1" theme="$2" palette="$3" tpl prefix out override dir
  tpl=$(target_field "$app" 2) || die "app desconhecido: $app (veja: hsapporo theme apps)"
  prefix=$(target_field "$app" 4)
  dir=$(theme_dir "$theme")
  override="$dir/${tpl%.tpl}"   # o tema pode trazer o arquivo pronto (ex.: btop.theme)
  if [[ -f $override ]]; then
    out=$(<"$override")
  else
    out=$(awk -f "$LIB/render.awk" -v palette="$palette" "$(template_path "$tpl")")
  fi
  if grep -q '{{' <<<"$out"; then
    echo "hsapporo theme: $app: tokens não resolvidos:" >&2
    grep -n '{{' <<<"$out" | head -5 >&2
    return 1
  fi
  header_for "$prefix" "$theme"
  printf '%s\n' "$out"
}

# ── posse dos arquivos ───────────────────────────────────────────────────────
manifest_hash() { [[ -f $MANIFEST ]] && awk -F'\t' -v p="$1" '$1 == p { h = $2 } END { if (h) print h }' "$MANIFEST"; }

manifest_record() {
  local path="$1" hash="$2" tmp
  mkdir -p "$STATE_DIR"
  tmp=$(mktemp "$MANIFEST.XXXXXX")
  { [[ -f $MANIFEST ]] && awk -F'\t' -v p="$path" '$1 != p' "$MANIFEST"; printf '%s\t%s\n' "$path" "$hash"; } >"$tmp"
  mv "$tmp" "$MANIFEST"
}

# 0 = o arquivo é nosso (ou não existe) e pode ser substituído
owned() {
  local dest="$1" known
  [[ -e $dest ]] || return 0
  head -n 3 "$dest" 2>/dev/null | grep -qF "$MARKER" && return 0
  known=$(manifest_hash "$dest")
  [[ -n $known && $known == "$(sha256sum "$dest" | cut -d' ' -f1)" ]]
}

# ── comandos ─────────────────────────────────────────────────────────────────
cmd_list() {
  local cur; cur=$(config_theme)
  all_themes | while read -r t; do
    local where="embutido"
    [[ -f $USER_THEMES/$t/colors.toml ]] && where="seu"
    printf '%s %-20s %s\n' "$([[ $t == "$cur" ]] && echo '*' || echo ' ')" "$t" "$where"
  done
}

cmd_current() {
  local cur; cur=$(config_theme)
  [[ -n $cur ]] || die "nenhum tema definido (use: hsapporo theme set <tema>)"
  echo "$cur"
}

cmd_show() {
  local name="${1:-$(config_theme)}"
  [[ -n $name ]] || die "informe o tema"
  palette_for "$name"
}

cmd_apps() {
  local enabled; enabled=" $(config_enabled_apps | tr '\n' ' ') "
  printf '%-11s %-4s %-58s %s\n' APP ON DESTINO DESCRIÇÃO
  targets | while IFS=$'\t' read -r app _ dest _ desc; do
    printf '%-11s %-4s %-58s %s\n' "$app" "$([[ $enabled == *" $app "* ]] && echo sim || echo -)" "$dest" "$desc"
  done
}

cmd_render() {
  local app="${1:-}" name="${2:-$(config_theme)}" tmp
  [[ -n $app && -n $name ]] || die "uso: hsapporo theme render <app> [tema]"
  tmp=$(mktemp); trap 'rm -f "$tmp"' RETURN
  palette_for "$name" >"$tmp"
  render_app "$app" "$name" "$tmp"
}

cmd_set() {
  local name="" dry=0 force=0 no_apply=0 apps=() a
  while (( $# )); do
    case "$1" in
      --dry-run) dry=1 ;;
      --force) force=1 ;;
      --no-apply) no_apply=1 ;;
      --app) apps+=("${2:?--app precisa de um nome}"); shift ;;
      -*) die "opção desconhecida: $1" ;;
      *) [[ -z $name ]] && name="$1" || die "argumento extra: $1" ;;
    esac
    shift
  done
  [[ -n $name ]] || die "uso: hsapporo theme set <tema> [--dry-run] [--app X] [--force]"
  theme_dir "$name" >/dev/null

  mkdir -p "$(dirname "$LOCK")"
  exec 9>"$LOCK"
  flock -w 10 9 || die "outra troca de tema está em andamento"

  # quais apps
  if (( ${#apps[@]} == 0 )); then
    if (( dry )); then mapfile -t apps < <(targets | cut -f1)
    else mapfile -t apps < <(config_enabled_apps)
    fi
  fi
  for a in "${apps[@]}"; do target_field "$a" 1 >/dev/null || die "app desconhecido: $a"; done

  # 1. renderizar tudo no staging
  rm -rf "$STAGING"; mkdir -p "$STAGING/files"
  palette_for "$name" >"$STAGING/palette.tsv"
  local failed=0
  for a in "${apps[@]}"; do
    render_app "$a" "$name" "$STAGING/palette.tsv" >"$STAGING/files/$a" || failed=1
  done
  (( failed )) && die "renderização falhou; nada foi aplicado (staging em $STAGING)"

  if (( dry )); then
    info "dry-run: tema '$name' renderizado em $STAGING/files/ (nada foi aplicado)"
    for a in "${apps[@]}"; do
      local dest; dest=$(expand_home "$(target_field "$a" 3)")
      local state="novo"
      [[ -e $dest ]] && { owned "$dest" && state="substitui (nosso)" || state="BLOQUEADO: arquivo seu, sem cabeçalho"; }
      printf '  %-11s → %s  [%s]\n' "$a" "$dest" "$state" >&2
    done
    return 0
  fi

  if (( ${#apps[@]} == 0 )); then
    info "nenhum app habilitado em $CONFIG_FILE ([apps] enabled = [...]); só o tema atual foi gravado."
    config_set_theme "$name"
    return 0
  fi

  # 2. conferir posse antes de mexer em qualquer coisa
  local blocked=()
  for a in "${apps[@]}"; do
    local dest; dest=$(expand_home "$(target_field "$a" 3)")
    owned "$dest" || blocked+=("$a → $dest")
  done
  if (( ${#blocked[@]} && ! force )); then
    info "hsapporo theme: estes destinos existem e não foram gerados pelo hokkaido_sapporo:"
    printf '  %s\n' "${blocked[@]}" >&2
    die "nada foi aplicado. Remova/renomeie os arquivos ou use --force."
  fi

  # 3. mover cada arquivo (gravação atômica no mesmo diretório do destino)
  for a in "${apps[@]}"; do
    local dest tmp
    dest=$(expand_home "$(target_field "$a" 3)")
    mkdir -p "$(dirname "$dest")"
    tmp=$(mktemp "$(dirname "$dest")/.hsapporo.XXXXXX")
    cat "$STAGING/files/$a" >"$tmp"
    chmod 644 "$tmp"
    mv -f "$tmp" "$dest"
    manifest_record "$dest" "$(sha256sum "$dest" | cut -d' ' -f1)"
    info "  ✓ $a → $dest"
  done

  config_set_theme "$name"

  # 4. aplicar ao vivo (falha de um applier não desfaz nada)
  if [[ -n ${HSAPPORO_NO_APPLY:-} || $no_apply == 1 ]]; then
    info "tema '$name' gravado (sem aplicar ao vivo)."
    return 0
  fi
  for a in "${apps[@]}"; do
    local applier="$ROOT/appliers/$a.sh"
    [[ -x $applier ]] || continue
    HSAPPORO_THEME="$name" HSAPPORO_MODE="$(awk -F'\t' '$1=="mode"{print $2}' "$STAGING/palette.tsv")" \
      HSAPPORO_DEST="$(expand_home "$(target_field "$a" 3)")" "$applier" || info "  ! $a: falha ao aplicar ao vivo (arquivo já foi gravado)"
  done
  info "tema '$name' aplicado."
}

cmd_from_image() {
  local args=() apply=0 name
  for a in "$@"; do [[ $a == --set ]] && apply=1 || args+=("$a"); done
  name=$(python3 -I "$LIB/from_image.py" "${args[@]}") || exit $?
  [[ -n $name && $apply == 1 && " ${args[*]} " != *" --stdout "* ]] && cmd_set "$name"
  [[ " ${args[*]} " == *" --stdout "* ]] && printf '%s\n' "$name"
  return 0
}

sub="${1:-help}"
(( $# )) && shift
case "$sub" in
  list | ls) cmd_list ;;
  current) cmd_current ;;
  show) cmd_show "$@" ;;
  apps) cmd_apps ;;
  render) cmd_render "$@" ;;
  set) cmd_set "$@" ;;
  from-image) cmd_from_image "$@" ;;
  from-nvim) exec python3 -I "$LIB/from_nvim.py" "$@" ;;
  tmux-official) exec python3 -I "$LIB/tmux_official.py" "$@" ;;
  help | -h | --help) usage ;;
  *) die "subcomando desconhecido: $sub (veja: hsapporo theme help)" ;;
esac
