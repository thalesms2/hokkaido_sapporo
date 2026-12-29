-- hokkaido_sapporo — colorscheme do Neovim que segue o tema do sistema.
--
-- • Lê a paleta gerada por `hsapporo theme set` em
--   stdpath("state")/hokkaido_sapporo/palette.lua
-- • Se a paleta trouxer `nvim = "<colorscheme>"` e ele estiver instalado, carrega
--   esse colorscheme (fica idêntico ao tema original); senão usa o motor próprio
--   (lua/hokkaido_sapporo/highlights.lua).
-- • Observa o arquivo da paleta: quando o tema do sistema muda, reaplica na hora —
--   mas só se o colorscheme ativo for o hokkaido_sapporo.
-- • Sem paleta (tema nunca aplicado), usa uma paleta padrão escura.
local M = {}

-- opções: after = função chamada depois de aplicar (ex.: fundo transparente),
-- inclusive quando a paleta muda e o tema é reaplicado sozinho.
M.opts = { after = nil }

function M.setup(opts)
  M.opts = vim.tbl_extend("force", M.opts, opts or {})
end

M.palette_path = vim.fn.stdpath("state") .. "/hokkaido_sapporo/palette.lua"

local defaults = {
  name = "padrão", mode = "dark", nvim = "",
  bg = "#1a1b26", dark_bg = "#13141c", darker_bg = "#0e0e14", lighter_bg = "#24283b",
  fg = "#a9b1d6", dark_fg = "#565f89", light_fg = "#b4bee6", bright_fg = "#c0caf5", muted = "#414868",
  accent = "#7aa2f7", cursor = "#c0caf5", selection = "#292e42", selection_fg = "#c0caf5", selection_bg = "#292e42",
  red = "#f7768e", orange = "#eb927b", yellow = "#e0af68", green = "#9ece6a", cyan = "#449dab",
  blue = "#7aa2f7", magenta = "#ad8ee6", brown = "#75493d",
  bright_red = "#ff7a93", bright_yellow = "#ff9e64", bright_green = "#b9f27c", bright_cyan = "#0db9d7",
  bright_blue = "#7da6ff", bright_magenta = "#bb9af7",
}

local function read_palette()
  local ok, p = pcall(dofile, M.palette_path)
  if not ok or type(p) ~= "table" then return vim.deepcopy(defaults) end
  return vim.tbl_extend("keep", p, defaults)
end

-- procura o colorscheme nos plugins instalados pelo Themify (que só entram no
-- runtimepath quando escolhidos); põe no runtimepath e roda o `before` do usuário
local function from_themify(name)
  local ok, m = pcall(require, "themify.core.manager")
  if not ok or type(m.colorschemes_data) ~= "table" then return false end
  for id, d in pairs(m.colorschemes_data) do
    if d.type == "remote" and d.status == "installed" and vim.list_contains(d.themes or {}, name) then
      if not vim.list_contains(m.loaded_colorschemes or {}, id) then
        vim.opt.rtp:append(d.path)
        if m.loaded_colorschemes then table.insert(m.loaded_colorschemes, id) end
      end
      if type(d.before) == "function" then pcall(d.before, name) end
      return true
    end
  end
  return false
end

local function colors_file(name)
  return vim.api.nvim_get_runtime_file("colors/" .. name .. ".lua", false)[1]
    or vim.api.nvim_get_runtime_file("colors/" .. name .. ".vim", false)[1]
end

-- tenta carregar o colorscheme original do tema; true se conseguiu.
-- Carrega o arquivo de cores direto: um `:colorscheme` aninhado dentro de
-- outro colorscheme não aplica nada.
local function delegate(name)
  if not name or name == "" or name == "hokkaido_sapporo" then return false end
  local file = colors_file(name)
  if not file and from_themify(name) then file = colors_file(name) end
  if not file then return false end
  return pcall(vim.cmd.source, file)
end

function M.load()
  local p = read_palette()
  M.palette = p

  if vim.g.colors_name then vim.cmd("hi clear") end
  vim.o.termguicolors = true
  vim.o.background = p.mode == "light" and "light" or "dark"

  if not delegate(p.nvim) then
    require("hokkaido_sapporo.highlights").apply(p)
  end

  -- o nome continua sendo hokkaido_sapporo mesmo quando delega
  vim.g.colors_name = "hokkaido_sapporo"
  if type(M.opts.after) == "function" then pcall(M.opts.after, p) end
  M.watch()
end

-- observa a paleta (uma vez por instância) e reaplica quando ela muda
function M.watch()
  if M._watcher then return end
  local uv = vim.uv or vim.loop
  local dir = vim.fs.dirname(M.palette_path)
  vim.fn.mkdir(dir, "p")
  local handle = uv.new_fs_event()
  if not handle then return end
  M._watcher = handle
  local pending = false
  -- observa a pasta: a troca de tema substitui o arquivo (mv), o que quebra um watch no arquivo
  handle:start(dir, {}, function(err, fname)
    if err or (fname and fname ~= "palette.lua") or pending then return end
    pending = true
    vim.defer_fn(function()
      pending = false
      if vim.g.colors_name == "hokkaido_sapporo" then
        M.load()
        vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "hokkaido_sapporo", modeline = false })
      end
    end, 150)
  end)
end

return M
