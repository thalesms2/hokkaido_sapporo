-- hokkaido_sapporo — registro de atalhos para o seletor no walker (SUPER+?)
-- Carregar ANTES dos outros binds: require("conf.keybinds") antes de require("conf.binds").
--
-- Embrulha hl.bind: cada atalho criado depois deste arquivo fica guardado (tecla, ação e
-- descrição). A descrição vem de { description = "…" } nas opções do bind ou, se não houver,
-- do comentário no fim da linha do hl.bind (ex.: hl.bind("SUPER + Q", …) -- Fecha a janela).
--
-- Usado por `hsapporo keybinds`:
--   hyprctl eval 'hsapporo_dump_binds("/caminho/arquivo.tsv")'   lista em TSV
--   hyprctl eval 'hsapporo_run_bind(12)'                         executa o atalho nº 12

local M = { list = {} }
_G.hsapporo_keybinds = M

-- evita embrulhar duas vezes se o arquivo for carregado de novo no mesmo estado Lua
local original = rawget(hl, "__hsapporo_bind") or hl.bind
hl.__hsapporo_bind = original

local lines_cache = {}
local function trailing_comment(source, line)
    if type(source) ~= "string" or source:sub(1, 1) ~= "@" or not line then return nil end
    local path = source:sub(2)
    local lines = lines_cache[path]
    if not lines then
        lines = {}
        local f = io.open(path, "r")
        if f then
            for l in f:lines() do lines[#lines + 1] = l end
            f:close()
        end
        lines_cache[path] = lines
    end
    local text = lines[line]
    if not text then return nil end
    -- só o comentário depois do fechamento do hl.bind(...) — evita pegar "--opções" de comandos
    return text:match("%)%s*%-%-%s*(.-)%s*$")
end

-- lembra como cada dispatcher foi criado (nome + argumentos), para descrever os
-- atalhos sem comentário: hl.dsp.exec_cmd("ghostty") → "ghostty"
local made = setmetatable({}, { __mode = "k" })

local function describe(v, depth)
    depth = depth or 0
    if type(v) == "string" then return v end
    if type(v) ~= "table" or depth > 1 then return tostring(v) end
    local parts = {}
    for k, x in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. describe(x, depth + 1) end
    table.sort(parts)
    return table.concat(parts, " ")
end

local function wrap_factories(tbl, prefix)
    for name, f in pairs(tbl) do
        if type(f) == "function" and not rawget(tbl, "__hsapporo_" .. name) then
            tbl["__hsapporo_" .. name] = f
            tbl[name] = function(...)
                local d = f(...)
                local args = { ... }
                local text = #args > 0 and describe(args[1]) or ""
                pcall(function() made[d] = name == "exec_cmd" and text or (prefix .. name .. (text ~= "" and " " .. text or "")) end)
                return d
            end
        end
    end
end
pcall(function()
    wrap_factories(hl.dsp, "")
    for sub, t in pairs(hl.dsp) do
        if type(t) == "table" then wrap_factories(t, sub .. ".") end
    end
end)

local function action_name(action, info)
    if type(action) == "function" then
        return "ação Lua (" .. ((info and info.short_src or ""):match("[^/]+$") or "?") .. ":" .. tostring(info and info.currentline or "?") .. ")"
    end
    local ok, m = pcall(function() return made[action] end)
    if ok and m then return m end
    local s = tostring(action)
    return s:match("Dispatcher%((.-)%)") or s
end

hl.bind = function(keys, action, opts)
    local kb = original(keys, action, opts)
    local info = debug.getinfo(2, "Sl")
    local desc = opts and (opts.description or opts.desc)
    if not desc or desc == "" then desc = trailing_comment(info and info.source, info and info.currentline) end
    M.list[#M.list + 1] = {
        keys = keys,
        action = action,
        desc = desc or "",
        kind = action_name(action, info),
        file = info and info.short_src or "",
    }
    return kb
end

local function clean(s) return (tostring(s or ""):gsub("[\t\n]", " ")) end

function _G.hsapporo_dump_binds(path)
    local f = io.open(path, "w")
    if not f then return end
    for i, b in ipairs(M.list) do
        f:write(i, "\t", clean(b.keys), "\t", clean(b.desc), "\t", clean(b.kind), "\t", clean(b.file), "\n")
    end
    f:close()
end

function _G.hsapporo_run_bind(i)
    local b = M.list[tonumber(i)]
    if not b then return end
    if type(b.action) == "function" then b.action() else hl.dispatch(b.action) end
end

return M
