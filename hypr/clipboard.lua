-- hokkaido_sapporo — clipboard unificado + histórico
-- Destino: ~/.config/hypr/conf/clipboard.lua  →  carregado com require("conf.clipboard")
--
-- Copiar/colar/recortar "universal": o mesmo atalho funciona em qualquer janela.
-- Em terminais envia Ctrl+Shift+C/V; no resto, Ctrl+C/V.
-- As teclas são enviadas com send_key_state (down/up separados) direto para a
-- superfície focada; um teclado virtual (wtype) não serve aqui porque o SUPER
-- fisicamente pressionado se misturaria ao atalho injetado.

local hsapporo = os.getenv("HOME") .. "/.local/bin/hsapporo"

-- Atalhos (nil desliga). Ver conflitos com binds.lua antes de instalar.
local keys = {
    copy       = "SUPER + C",
    paste      = "SUPER + V",          -- hoje: cliphist | rofi (quebrado)
    cut        = "SUPER + X",
    select_all = nil,                  -- o upstream usa SUPER + A, mas aqui é o pypr volume
    history    = "SUPER + CTRL + V",
}

-- Classes tratadas como terminal (mesma lista do `hsapporo clipboard paste`)
local terminals = {
    ["com.mitchellh.ghostty"] = true,
    ["kitty"] = true,
    ["Alacritty"] = true,
    ["foot"] = true,
    ["org.codeberg.dnkl.foot"] = true,
    ["org.wezfurlong.wezterm"] = true,
}

local function active_is_terminal()
    local w = hl.get_active_window()
    return w ~= nil and terminals[w.class] == true
end

-- down/up separados: contorna o send_shortcut às vezes deixar a tecla "presa"
local function send_once(mods, key)
    return function()
        hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
        hl.timer(function()
            hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
        end, { timeout = 50, type = "oneshot" })
    end
end

local function universal(mods, key, term_mods, term_key)
    return function()
        if active_is_terminal() then
            send_once(term_mods, term_key)()
        else
            send_once(mods, key)()
        end
    end
end

if keys.copy       then hl.bind(keys.copy,       universal("CTRL", "C", "CTRL SHIFT", "C"), { description = "copiar (qualquer janela)" }) end
if keys.paste      then hl.bind(keys.paste,      universal("CTRL", "V", "CTRL SHIFT", "V"), { description = "colar (qualquer janela)" }) end
if keys.cut        then hl.bind(keys.cut,        send_once("CTRL", "X"), { description = "recortar" }) end
if keys.select_all then hl.bind(keys.select_all, send_once("CTRL", "A"), { description = "selecionar tudo" }) end
if keys.history    then hl.bind(keys.history,    hl.dsp.exec_cmd(hsapporo .. " clipboard menu"), { description = "histórico do clipboard" }) end

-- O watcher do histórico roda como serviço do usuário (hokkaido_sapporo-clipboard.service)
-- e a regra de layer sem animação está em conf/shell.lua.
