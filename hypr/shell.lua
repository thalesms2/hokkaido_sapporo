-- hokkaido_sapporo — atalhos do shell e das funcionalidades (fases 4 e 5)
-- Destino: ~/.config/hypr/conf/shell.lua  →  carregado com require("conf.shell")
-- (o clipboard fica em conf/clipboard.lua). Para desligar um atalho, ponha nil.
-- Cada entrada: { ação, descrição } — a descrição aparece no seletor de atalhos (SUPER+?).
-- Antes de instalar: tirar o SUPER + ESCAPE antigo (hyprlock) do conf/binds.lua.

local hs = os.getenv("HOME") .. "/.local/bin/hsapporo"
local function run(args) return hl.dsp.exec_cmd(hs .. " " .. args) end

local binds = {
    -- atalhos
    ["SUPER + SHIFT + slash"]       = { run("keybinds menu"), "seletor de atalhos (SUPER+?)" },
    -- sessão
    ["SUPER + ESCAPE"] = { run("shell lock lock"), "bloquear a tela" },
    ["SUPER + CTRL + O"] = { run("shell toggles menu"), "menu de toggles" },
    ["SUPER + CTRL + I"] = { run("toggle stay-awake"), "ficar acordado (liga/desliga)" },
    ["SUPER + SHIFT + SPACE"] = { run("toggle bar"), "mostrar/esconder a barra" },
    ["SUPER + SHIFT + BackSpace"] = { run("toggle gaps"), "espaço entre janelas (liga/desliga)" },
    -- notificações
    ["SUPER + CTRL + N"] = { run("notifications menu"), "notificações no walker" },
    ["SUPER + CTRL + comma"] = { run("shell bar toggle notifications"), "painel de notificações" },
    ["SUPER + CTRL + ALT + comma"] = { run("toggle dnd"), "não perturbe" },
    ["SUPER + SHIFT + ALT + comma"] = { run("shell notifications restore"), "trazer de volta as últimas notificações" },
    ["SUPER + CTRL + ALT + T"] = { run("notice time"), "aviso de data e hora" },
    ["SUPER + CTRL + ALT + B"] = { run("notice battery"), "aviso de bateria" },
    -- lembretes
    ["SUPER + CTRL + R"] = { run("reminder new"), "novo lembrete" },
    ["SUPER + CTRL + ALT + R"] = { run("shell bar toggle reminders"), "lista de lembretes" },
    ["SUPER + CTRL + SHIFT + R"] = { run("reminder clear"), "limpar lembretes" },
    -- captura
    ["SUPER + CTRL + Print"] = { run("capture text"), "copiar texto da tela (OCR)" },
    ["SUPER + ALT + Print"] = { run("capture record"), "gravar a tela (liga/desliga)" },
    -- ditado
    ["ALT + SPACE"] = { run("dictation toggle"), "ditado por voz (liga/desliga)" },
    -- wallpaper
    ["SUPER + CTRL + W"] = { run("wallpaper pick"), "escolher wallpaper" },
}

for key, b in pairs(binds) do
    if b then hl.bind(key, b[1], { description = b[2] }) end
end

-- painéis do shell sem animação de janela
hl.layer_rule({ match = { namespace = "^hokkaido_sapporo-.*" }, no_anim = true })
