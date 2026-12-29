#!/usr/bin/awk -f
# Renderiza um template trocando os tokens {{ … }} pela paleta.
#
# Uso: awk -f render.awk -v palette=<arquivo.tsv> template.tpl > saida
#   palette: saída do palette.awk ("chave<TAB>valor")
#
# Tokens:
#   {{ cor }}                       #rrggbb (ou o valor como está)
#   {{ cor_strip }}                 rrggbb
#   {{ cor_rgb }}                   r,g,b
#   {{ mix a b 30% }}               mistura de a com b (a, b = chave ou #hex)
#   {{ mix_strip … }} {{ mix_rgb … }}
#   {{ hypr_gradient chave padrão }}   valor Lua p/ bordas do Hyprland:
#                                      "cor"  ou  { colors = { "c1", "c2" }, angle = 45 }
#   {{ gradient_start chave padrão }}  primeira cor do gradiente, em #rrggbb
#   {{ shell_gradient chave padrão }}  gradiente em "#hex #hex 45deg" (shell)
#   {{ opt chave }}                 valor da chave, ou vazio se não existir (chaves opcionais, ex.: nvim)
#   (chave = item da paleta; padrão = outra chave ou valor literal, usado se a chave não existir)
#
# Token desconhecido fica como está; quem chama valida que não sobrou "{{".

function hexval(c) { return index("0123456789abcdef", tolower(c)) - 1 }
function byte(hex, i) { return hexval(substr(hex, i, 1)) * 16 + hexval(substr(hex, i + 1, 1)) }
function is_hex(v) { return v ~ /^#[0-9A-Fa-f]{6}$/ }
function strip(v) { sub(/^#/, "", v); return v }
function rgb(v,    h) { h = strip(v); return byte(h, 1) "," byte(h, 3) "," byte(h, 5) }

function mix(start, end, amount,    s, e, r, g, b) {
  s = strip(start); e = strip(end)
  if (amount ~ /%$/) { sub(/%$/, "", amount); amount = amount / 100 }
  else { amount += 0; if (amount > 1) amount = amount / 100 }
  if (amount < 0) amount = 0
  if (amount > 1) amount = 1
  r = int(byte(s, 1) * (1 - amount) + byte(e, 1) * amount + 0.5)
  g = int(byte(s, 3) * (1 - amount) + byte(e, 3) * amount + 0.5)
  b = int(byte(s, 5) * (1 - amount) + byte(e, 5) * amount + 0.5)
  return sprintf("#%02x%02x%02x", r, g, b)
}

# chave da paleta → valor; senão o próprio texto
function ref(x) { return (x in P) ? P[x] : x }
function with_default(key, fallback) {
  if ((key in P) && P[key] != "") return P[key]
  if (fallback == "") return ""
  return ref(fallback)
}

# separa um gradiente "c1 c2 … [45deg]" em G[1..n] (cores resolvidas) e GANGLE
function parse_gradient(spec,    parts, n, i, k) {
  delete G; GN = 0; GANGLE = ""
  n = split(spec, parts, /[[:space:]]+/)
  for (i = 1; i <= n; i++) {
    if (parts[i] == "") continue
    if (parts[i] ~ /^-?[0-9]+(\.[0-9]+)?deg$/) { GANGLE = parts[i]; sub(/deg$/, "", GANGLE) }
    else G[++GN] = ref(parts[i])
  }
}

# qualquer forma de cor do Hyprland → #rrggbb (quando possível)
function to_hex(c,    m, r, g, b) {
  c = ref(c)
  if (c ~ /^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$/) return substr(c, 1, 7)
  if (match(c, /^[Rr][Gg][Bb][Aa]?\([0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?\)$/)) {
    m = c; sub(/^[^(]*\(/, "", m); return "#" substr(m, 1, 6)
  }
  if (c ~ /^[Rr][Gg][Bb][Aa]?\([0-9]+,[0-9]+,[0-9]+(,[0-9.]+)?\)$/) {
    m = c; sub(/^[^(]*\(/, "", m); sub(/\)$/, "", m); split(m, a, ",")
    r = a[1] > 255 ? 255 : a[1]; g = a[2] > 255 ? 255 : a[2]; b = a[3] > 255 ? 255 : a[3]
    return sprintf("#%02x%02x%02x", r, g, b)
  }
  if (c ~ /^0x[0-9A-Fa-f]{8}$/) return "#" substr(c, 5, 6)
  return c
}

function hypr_gradient(spec,    out, i) {
  parse_gradient(spec)
  if (GN == 0) return "\"" spec "\""
  if (GN == 1) return "\"" G[1] "\""
  out = "{ colors = {"
  for (i = 1; i <= GN; i++) out = out (i > 1 ? "," : "") " \"" G[i] "\""
  out = out " }"
  if (GANGLE != "") out = out ", angle = " GANGLE
  return out " }"
}

function gradient_start(spec) {
  parse_gradient(spec)
  return GN == 0 ? to_hex(spec) : to_hex(G[1])
}

function shell_gradient(spec,    out, i) {
  parse_gradient(spec)
  if (GN == 0) return spec
  out = ""
  for (i = 1; i <= GN; i++) out = out (i > 1 ? " " : "") to_hex(G[i])
  if (GANGLE != "") out = out " " GANGLE "deg"
  return out
}

# avalia o conteúdo de um token; devolve "\001" se não reconhecer
function evaluate(t,    w, n, base, v) {
  gsub(/^[[:space:]]+|[[:space:]]+$/, "", t)
  n = split(t, w, /[[:space:]]+/)
  if (n == 1) {
    if (t in P) return P[t]
    if (t ~ /_strip$/) { base = substr(t, 1, length(t) - 6); if ((base in P) && is_hex(P[base])) return strip(P[base]) }
    if (t ~ /_rgb$/)   { base = substr(t, 1, length(t) - 4); if ((base in P) && is_hex(P[base])) return rgb(P[base]) }
    return "\001"
  }
  if (w[1] ~ /^mix(_strip|_rgb)?$/ && n == 4) {
    if (!is_hex(ref(w[2])) || !is_hex(ref(w[3]))) return "\001"
    v = mix(ref(w[2]), ref(w[3]), w[4])
    if (w[1] == "mix_strip") return strip(v)
    if (w[1] == "mix_rgb") return rgb(v)
    return v
  }
  if (w[1] == "opt" && n == 2) return (w[2] in P) ? P[w[2]] : ""
  if (w[1] == "hypr_gradient")  return hypr_gradient(with_default(w[2], w[3]))
  if (w[1] == "gradient_start") return gradient_start(with_default(w[2], w[3]))
  if (w[1] == "shell_gradient") return shell_gradient(with_default(w[2], w[3]))
  return "\001"
}

BEGIN {
  if (palette == "") { print "render: falta -v palette=<arquivo>" > "/dev/stderr"; exit 2 }
  FS = "\t"
  while ((getline row < palette) > 0) {
    split(row, kv, "\t")
    P[kv[1]] = kv[2]
  }
  close(palette)
  FS = " "
}

{
  line = $0; out = ""
  while ((s = index(line, "{{")) > 0) {
    rest = substr(line, s + 2)
    e = index(rest, "}}")
    if (e == 0) break
    v = evaluate(substr(rest, 1, e - 1))
    if (v == "\001") { out = out substr(line, 1, s + 1 + e + 1); line = substr(rest, e + 2); continue }
    out = out substr(line, 1, s - 1) v
    line = substr(rest, e + 2)
  }
  print out line
}
