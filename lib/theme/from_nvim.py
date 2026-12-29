#!/usr/bin/env python3
"""hsapporo theme from-nvim — cria temas do sistema a partir dos colorschemes do Neovim (Themify).

Uso: hsapporo theme from-nvim [--dry-run] [--force] [--only nome1,nome2] [--list]

• Abre o Neovim sem interface com a sua config, carrega cada colorscheme instalado pelo
  Themify (sem os before/after da sua config, para não pegar fundo transparente) e lê as
  cores: Normal, Visual, Comment, LineNr, CursorLine, NormalFloat, grupos de sintaxe e as
  16 cores de terminal (vim.g.terminal_color_N).
• Gera ~/.config/hokkaido_sapporo/themes/<nome>/colors.toml com `nvim = "<colorscheme>"`:
  ao aplicar o tema, o Neovim usa o colorscheme original e o resto do sistema, as cores dele.
• Pula: colorscheme sem fundo opaco, cores idênticas a outro já gerado (apelidos como
  catppuccin = catppuccin-mocha) e nomes repetidos entre plugins. Nome igual a um tema
  embutido ganha o sufixo "-nvim".
• Só sobrescreve temas que ele mesmo gerou (cabeçalho "from-nvim"), a não ser com --force.
"""
import colorsys
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "hokkaido_sapporo"
USER_THEMES = CONFIG / "themes"
BUILTIN = {p.name for p in (ROOT / "themes").iterdir() if (p / "colors.toml").exists()}
MARK = "# gerado por `hsapporo theme from-nvim`"

GROUPS = ["Normal", "NormalFloat", "Visual", "Comment", "LineNr", "CursorLine", "StatusLine", "Pmenu",
          "Function", "Keyword", "Statement", "String", "Constant", "Number", "Type", "Special",
          "Identifier", "Error", "ErrorMsg", "WarningMsg", "DiagnosticError", "DiagnosticWarn",
          "DiagnosticInfo", "DiagnosticHint", "DiagnosticOk", "DiffAdd", "Title", "Directory", "CursorLineNr"]

LUA = r"""
local out = io.open(_G.HS_OUT, "w")
local groups = vim.json.decode(_G.HS_GROUPS)
local only = _G.HS_ONLY ~= "" and vim.split(_G.HS_ONLY, ",") or nil
local m = require("themify.core.manager")
local function hex(n) return n and string.format("#%06x", n) or nil end
for _, id in ipairs(m.colorschemes_id) do
  local d = m.colorschemes_data[id]
  if d.type == "remote" and d.status == "installed" then
    vim.opt.rtp:append(d.path)
    for _, theme in ipairs(d.themes or {}) do
      if not only or vim.tbl_contains(only, theme) then
        vim.cmd("hi clear")
        for i = 0, 15 do vim.g["terminal_color_" .. i] = nil end
        -- variantes claras que dependem do 'background' (min-theme-light, vimlight, edge…)
        local lname = theme:lower()
        local light = lname:find("light") or lname:find("day") or lname:find("dawn") or lname:find("latte")
          or lname:find("lighter") or lname:find("parchment") or lname:find("alucard")
        vim.o.background = light and "light" or "dark"
        local ok = pcall(vim.cmd.colorscheme, theme)
        if ok then
          local rec = { name = theme, plugin = id, background = vim.o.background, hl = {}, term = {} }
          for _, g in ipairs(groups) do
            local h = vim.api.nvim_get_hl(0, { name = g, link = false })
            rec.hl[g] = { fg = hex(h.fg), bg = hex(h.bg) }
          end
          for i = 0, 15 do
            local v = vim.g["terminal_color_" .. i]
            rec.term[i + 1] = (type(v) == "string" and v:match("^#%x%x%x%x%x%x$")) and v:lower() or vim.NIL
          end
          out:write(vim.json.encode(rec), "\n")
        end
      end
    end
  end
end
out:close()
"""


def die(msg, code=1):
    print(f"hsapporo theme from-nvim: {msg}", file=sys.stderr)
    sys.exit(code)


def extract(only):
    with tempfile.TemporaryDirectory() as tmp:
        script, out = Path(tmp) / "x.lua", Path(tmp) / "out.jsonl"
        script.write_text(LUA)
        cmd = ["nvim", "--headless",
               "-c", "sleep 2500m",           # deixa o Themify terminar de checar os colorschemes
               "-c", f"lua _G.HS_OUT={json.dumps(str(out))}; _G.HS_GROUPS={json.dumps(json.dumps(GROUPS))}; _G.HS_ONLY={json.dumps(only)}",
               "-c", f"luafile {script}", "-c", "qa!"]
        subprocess.run(cmd, capture_output=True, timeout=600)
        if not out.exists():
            die("o Neovim não gerou a lista (o Themify está instalado e configurado?)")
        return [json.loads(l) for l in out.read_text().splitlines() if l.strip()]


def lum(h):
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def first(*vals):
    for v in vals:
        if v:
            return v
    return None


def build(rec):
    hl, t = rec["hl"], rec["term"]
    def fg(g): return (hl.get(g) or {}).get("fg")
    def bg(g): return (hl.get(g) or {}).get("bg")
    def term(i): return t[i] if i < len(t) and t[i] else None

    background = first(bg("Normal"), bg("NormalFloat"), bg("Pmenu"))
    if not background:
        return None                              # sem fundo opaco: não dá para fazer um tema
    foreground = first(fg("Normal"), term(7), term(15))
    if not foreground:
        return None
    mode = "light" if lum(background) > 0.5 else "dark"

    p = {"mode": mode, "background": background, "foreground": foreground}
    p["red"] = first(term(1), fg("DiagnosticError"), fg("Error"), fg("ErrorMsg"))
    p["green"] = first(term(2), fg("String"), fg("DiagnosticOk"), fg("DiffAdd"))
    p["yellow"] = first(term(3), fg("DiagnosticWarn"), fg("WarningMsg"), fg("Type"))
    p["blue"] = first(term(4), fg("Function"), fg("DiagnosticInfo"), fg("Directory"))
    p["magenta"] = first(term(5), fg("Keyword"), fg("Statement"))
    p["cyan"] = first(term(6), fg("DiagnosticHint"), fg("Type"), fg("Special"))
    p["orange"] = first(fg("Constant"), fg("Number"))
    for i, k in ((9, "red"), (10, "green"), (11, "yellow"), (12, "blue"), (13, "magenta"), (14, "cyan")):
        if term(i):
            p["bright_" + k] = term(i)
    p["accent"] = first(fg("Function"), fg("Title"), p.get("blue"), fg("CursorLineNr"))
    p["selection"] = bg("Visual")
    p["dark_foreground"] = fg("Comment")
    p["muted"] = first(fg("LineNr"), fg("Comment"))
    if bg("CursorLine") and bg("CursorLine") != background:
        p["lighter_background"] = bg("CursorLine")
    alt = first(*(x for x in (bg("NormalFloat"), bg("StatusLine"), bg("Pmenu")) if x and x != background))
    if alt:
        # o "outro" fundo vira dark_background se for mais escuro (tema escuro) / claro (tema claro)
        darker = lum(alt) < lum(background)
        if (mode == "dark") == darker:
            p["dark_background"] = alt
        elif "lighter_background" not in p:
            p["lighter_background"] = alt
    p = {k: v for k, v in p.items() if v}
    if len([k for k in ("red", "green", "yellow", "blue", "magenta", "cyan") if k in p]) < 6:
        return None                              # paleta incompleta demais
    return p


ORDER = ["mode", None, "accent", "selection", "muted", None,
         "background", "dark_background", "lighter_background", None,
         "foreground", "dark_foreground", None,
         "red", "yellow", "orange", "green", "cyan", "blue", "magenta", None,
         "bright_red", "bright_yellow", "bright_green", "bright_cyan", "bright_blue", "bright_magenta"]


def toml(name, rec, p):
    lines = [MARK, f"# colorscheme {rec['name']} do plugin {rec['plugin']} (Themify)", ""]
    last_blank = True
    for k in ORDER:
        if k is None:
            if not last_blank:
                lines.append(""); last_blank = True
        elif k in p:
            lines.append(f'{k} = "{p[k]}"'); last_blank = False
    while lines and lines[-1] == "":
        lines.pop()
    lines += ["", "# Neovim: usa o colorscheme original", f'nvim = "{rec["name"]}"']
    return "\n".join(lines) + "\n"


def main(argv):
    if any(a in ("-h", "--help", "help") for a in argv):
        print(__doc__.strip())
        return 0
    dry, force, listing = "--dry-run" in argv, "--force" in argv, "--list" in argv
    only = ""
    if "--only" in argv:
        only = argv[argv.index("--only") + 1]

    recs = extract(only)
    seen_names, seen_palettes, plan, skipped = set(), {}, [], []
    # nomes mais específicos primeiro, para o apelido (catppuccin) perder para o real (catppuccin-mocha)
    for rec in sorted(recs, key=lambda r: (-len(r["name"]), r["name"])):
        p = build(rec)
        if not p:
            skipped.append((rec["name"], "sem fundo opaco ou paleta incompleta")); continue
        lname = rec["name"].lower()
        if p["mode"] == "dark" and any(w in lname for w in ("light", "day", "dawn", "latte")):
            skipped.append((rec["name"], "variante clara depende do setup do plugin (saiu escura)")); continue
        key = json.dumps(p, sort_keys=True)
        if key in seen_palettes:
            skipped.append((rec["name"], f"cores iguais a {seen_palettes[key]}")); continue
        if rec["name"].lower() in seen_names:
            skipped.append((rec["name"], "nome repetido em outro plugin")); continue
        name = rec["name"].lower().replace("_", "-").replace(" ", "-")
        if name in BUILTIN:
            name += "-nvim"
        seen_names.add(rec["name"].lower())
        seen_palettes[key] = name
        plan.append((name, rec, p))

    plan.sort(key=lambda x: x[0])
    if listing:
        for name, rec, p in plan:
            print(f"{name:<32} {p['mode']:<5} {rec['plugin']}")
        for n, why in sorted(skipped):
            print(f"  (pulado) {n}: {why}")
        return 0

    written = kept = 0
    for name, rec, p in plan:
        dest = USER_THEMES / name / "colors.toml"
        if dest.exists() and not force and MARK not in dest.read_text().splitlines()[0]:
            print(f"! {name}: já existe um tema seu com esse nome (use --force)", file=sys.stderr)
            kept += 1
            continue
        if dry:
            print(f"  {dest}")
        else:
            dest.parent.mkdir(parents=True, exist_ok=True)
            tmp = dest.with_suffix(".tmp")
            tmp.write_text(toml(name, rec, p))
            os.replace(tmp, dest)
        written += 1
    verb = "seriam criados" if dry else "criados/atualizados"
    print(f"{written} temas {verb} em {USER_THEMES}; {len(skipped)} pulados; {kept} mantidos (seus)", file=sys.stderr)
    print("veja: hsapporo theme list   ·   aplicar: hsapporo theme set <nome>   ·   pulados: --list", file=sys.stderr)
    if not dry:
        # barra oficial de tmux para os temas que têm (tokyonight, nightfox, rose-pine…)
        subprocess.run([sys.executable, "-I", str(Path(__file__).with_name("tmux_official.py"))])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
