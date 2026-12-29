#!/usr/bin/awk -f
# Lê um colors.toml e imprime a paleta resolvida: "chave<TAB>valor", ordenada.
#
# Uso: awk -f palette.awk [-v raw=1] [-v light_mode_file=1] colors.toml
#   raw=1             só as chaves definidas no arquivo (sem derivar nada)
#   light_mode_file=1 existe um arquivo light.mode ao lado (força mode=light)
#
# Resolução (compatível com os temas do upstream):
#   1. nomes curtos antigos (bg, fg, dark_bg…) e ANSI (color0..15, purple)
#      preenchem os nomes semânticos que faltarem;
#   2. tons que faltarem são derivados por mistura (mix) com preto/branco;
#   3. os nomes ANSI e curtos são recriados a partir dos semânticos, para
#      templates antigos;
#   4. mode: chave `mode`, `theme_type`, arquivo light.mode, luminância do fundo.

function hexval(c) { return index("0123456789abcdef", tolower(c)) - 1 }
function byte(hex, i) { return hexval(substr(hex, i, 1)) * 16 + hexval(substr(hex, i + 1, 1)) }

# mistura start→end; amount em fração (0.3) ou porcentagem ("30%")
function mix(start, end, amount,    s, e, r, g, b) {
  s = start; e = end
  sub(/^#/, "", s); sub(/^#/, "", e)
  if (amount ~ /%$/) { sub(/%$/, "", amount); amount = amount / 100 }
  else { amount += 0; if (amount > 1) amount = amount / 100 }
  if (amount < 0) amount = 0
  if (amount > 1) amount = 1
  r = int(byte(s, 1) * (1 - amount) + byte(e, 1) * amount + 0.5)
  g = int(byte(s, 3) * (1 - amount) + byte(e, 3) * amount + 0.5)
  b = int(byte(s, 5) * (1 - amount) + byte(e, 5) * amount + 0.5)
  return sprintf("#%02x%02x%02x", r, g, b)
}

function has(k) { return (k in P) && P[k] != "" }
function alias(k, from) { if (!has(k) && has(from)) P[k] = P[from] }
function dflt(k, v) { if (!has(k) && v != "") P[k] = v }
function first(a, b, c, d) { return a != "" ? a : (b != "" ? b : (c != "" ? c : d)) }
function get(k) { return has(k) ? P[k] : "" }

{
  line = $0
  sub(/\r$/, "", line)
  if (line ~ /^[[:space:]]*(#|$)/) next
  if (line ~ /^[[:space:]]*\[/) next              # tabelas TOML não fazem parte da paleta
  eq = index(line, "=")
  if (!eq) next
  key = substr(line, 1, eq - 1)
  val = substr(line, eq + 1)
  gsub(/["' \t]/, "", key)
  if (val ~ /["']/) {
    sub(/^[^"']*["']/, "", val)
    sub(/["'].*$/, "", val)
  } else {
    sub(/[[:space:]]+#.*$/, "", val)
    gsub(/^[[:space:]]+|[[:space:]]+$/, "", val)
  }
  if (key !~ /^[A-Za-z0-9_-]+$/) {
    printf "palette: chave ignorada (caracteres inválidos): %s\n", key > "/dev/stderr"
    next
  }
  # valores entram em substituições de texto: sem barra invertida, & ou |
  if (val !~ /^[A-Za-z0-9#(),._+\/% -]*$/) {
    printf "palette: %s ignorada (caracteres inválidos no valor)\n", key > "/dev/stderr"
    next
  }
  P[key] = val
  if (raw) print key "\t" val
}

END {
  if (raw) exit

  # 1. nomes curtos antigos → semânticos
  split("background:bg dark_background:dark_bg darker_background:darker_bg lighter_background:lighter_bg foreground:fg dark_foreground:dark_fg light_foreground:light_fg bright_foreground:bright_fg", L, " ")
  for (i in L) { split(L[i], kv, ":"); alias(kv[1], kv[2]); SHORT[kv[1]] = kv[2] }

  alias("background", "color0"); alias("foreground", "color7")
  if (has("background")) P["color0"] = P["background"]
  if (has("foreground")) P["color7"] = P["foreground"]

  split("red:color1 green:color2 yellow:color3 blue:color4 magenta:color5 cyan:color6 bright_red:color9 bright_green:color10 bright_yellow:color11 bright_blue:color12 bright_magenta:color13 bright_cyan:color14", A, " ")
  for (i in A) { split(A[i], kv, ":"); alias(kv[1], kv[2]) }
  alias("magenta", "purple"); alias("bright_magenta", "bright_purple")

  # 2. tons derivados
  dflt("light_foreground", first(get("color7"), get("foreground")))
  dflt("bright_foreground", first(get("color15"), get("foreground")))
  P["cursor"] = get("bright_foreground")
  dflt("lighter_background", first(get("color0"), get("background")))
  dflt("dark_foreground", first(get("color8"), get("foreground")))
  dflt("muted", first(get("color8"), get("dark_foreground")))
  dflt("selection", first(get("selection_background"), get("color8"), get("color0"), get("background")))
  dflt("selection_background", get("selection"))
  dflt("selection_foreground", get("bright_foreground"))
  dflt("orange", get("yellow"))
  if (has("orange")) dflt("brown", mix(P["orange"], "#000000", 0.5))
  if (has("background")) {
    dflt("dark_background", mix(P["background"], "#000000", 0.25))
    dflt("darker_background", mix(P["background"], "#000000", 0.5))
  }
  n = split("red yellow green cyan blue magenta", B, " ")
  for (i = 1; i <= n; i++) if (has(B[i])) dflt("bright_" B[i], mix(P[B[i]], "#ffffff", 0.2))
  alias("purple", "magenta"); alias("bright_purple", "bright_magenta")

  # 3. nomes ANSI e curtos para templates antigos
  split("color0:background color1:red color2:green color3:yellow color4:blue color5:magenta color6:cyan color7:foreground color8:muted color9:bright_red color10:bright_green color11:bright_yellow color12:bright_blue color13:bright_magenta color14:bright_cyan color15:bright_foreground", C, " ")
  for (i in C) { split(C[i], kv, ":"); alias(kv[1], kv[2]) }
  alias("accent", "color4")
  for (k in SHORT) if (has(k)) P[SHORT[k]] = P[k]

  # 4. modo
  dflt("mode", get("theme_type"))
  if (!has("mode")) {
    if (light_mode_file) P["mode"] = "light"
    else if (get("background") ~ /^#[0-9A-Fa-f]{6}$/) {
      h = substr(P["background"], 2)
      P["mode"] = (byte(h, 1) + byte(h, 3) + byte(h, 5) > 382) ? "light" : "dark"
    } else P["mode"] = "dark"
  }
  P["theme_type"] = P["mode"]

  cmd = "LC_ALL=C sort"
  for (k in P) print k "\t" P[k] | cmd
  close(cmd)
}
