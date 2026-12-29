-- Motor de highlights: transforma a paleta do sistema em grupos do Neovim.
-- Cobre a base do Vim, Treesitter, LSP, diagnósticos e os plugins em uso.
local M = {}

local function hex(c) return tonumber(c:sub(2, 3), 16), tonumber(c:sub(4, 5), 16), tonumber(c:sub(6, 7), 16) end

-- mistura a→b (amount 0..1)
local function mix(a, b, amount)
  if not (a and b and a:match("^#%x%x%x%x%x%x$") and b:match("^#%x%x%x%x%x%x$")) then return a end
  local ar, ag, ab = hex(a)
  local br, bg, bb = hex(b)
  local function ch(x, y) return math.floor(x * (1 - amount) + y * amount + 0.5) end
  return string.format("#%02x%02x%02x", ch(ar, br), ch(ag, bg), ch(ab, bb))
end
M.mix = mix

function M.groups(p)
  local c = {
    bg = p.bg, bg_dark = p.dark_bg, bg_darker = p.darker_bg, bg_light = p.lighter_bg,
    fg = p.fg, fg_dark = p.dark_fg, fg_light = p.light_fg, fg_bright = p.bright_fg,
    muted = p.muted, accent = p.accent, sel = p.selection_bg, sel_fg = p.selection_fg,
    red = p.red, orange = p.orange, yellow = p.yellow, green = p.green, cyan = p.cyan,
    blue = p.blue, magenta = p.magenta, brown = p.brown,
  }
  c.comment = p.dark_fg
  c.border = mix(p.lighter_bg, p.fg, 0.25)
  c.line = mix(p.bg, p.lighter_bg, 0.6)
  c.diff_add = mix(p.bg, p.green, 0.18)
  c.diff_del = mix(p.bg, p.red, 0.18)
  c.diff_chg = mix(p.bg, p.blue, 0.15)
  c.diff_txt = mix(p.bg, p.blue, 0.32)
  local function tint(col) return mix(p.bg, col, 0.12) end

  local g = {
    -- editor
    Normal = { fg = c.fg, bg = c.bg },
    NormalNC = { fg = c.fg, bg = c.bg },
    NormalFloat = { fg = c.fg, bg = c.bg_dark },
    FloatBorder = { fg = c.border, bg = c.bg_dark },
    FloatTitle = { fg = c.accent, bg = c.bg_dark, bold = true },
    ColorColumn = { bg = c.bg_dark },
    Conceal = { fg = c.muted },
    Cursor = { fg = c.bg, bg = p.cursor },
    lCursor = { link = "Cursor" },
    CursorIM = { link = "Cursor" },
    CursorLine = { bg = c.line },
    CursorColumn = { link = "CursorLine" },
    CursorLineNr = { fg = c.accent, bold = true },
    LineNr = { fg = c.muted },
    LineNrAbove = { link = "LineNr" },
    LineNrBelow = { link = "LineNr" },
    SignColumn = { fg = c.muted },
    FoldColumn = { fg = c.muted },
    Folded = { fg = c.fg_dark, bg = c.bg_light },
    Directory = { fg = c.blue },
    EndOfBuffer = { fg = c.bg },
    ErrorMsg = { fg = c.red },
    WarningMsg = { fg = c.yellow },
    ModeMsg = { fg = c.fg_dark, bold = true },
    MoreMsg = { fg = c.blue },
    Question = { fg = c.blue },
    MsgArea = { fg = c.fg },
    WinSeparator = { fg = c.bg_light },
    VertSplit = { link = "WinSeparator" },
    Search = { fg = c.bg, bg = c.yellow },
    IncSearch = { fg = c.bg, bg = c.orange },
    CurSearch = { link = "IncSearch" },
    Substitute = { fg = c.bg, bg = c.red },
    MatchParen = { fg = c.orange, bold = true },
    NonText = { fg = c.muted },
    Whitespace = { fg = c.bg_light },
    SpecialKey = { fg = c.muted },
    Pmenu = { fg = c.fg, bg = c.bg_dark },
    PmenuSel = { fg = c.sel_fg, bg = c.sel, bold = true },
    PmenuSbar = { bg = c.bg_light },
    PmenuThumb = { bg = c.border },
    PmenuKind = { fg = c.blue, bg = c.bg_dark },
    PmenuExtra = { fg = c.fg_dark, bg = c.bg_dark },
    Visual = { bg = c.sel },
    VisualNOS = { link = "Visual" },
    QuickFixLine = { bg = c.sel, bold = true },
    StatusLine = { fg = c.fg, bg = c.bg_dark },
    StatusLineNC = { fg = c.muted, bg = c.bg_dark },
    TabLine = { fg = c.fg_dark, bg = c.bg_dark },
    TabLineFill = { bg = c.bg_darker },
    TabLineSel = { fg = c.bg, bg = c.accent, bold = true },
    WinBar = { fg = c.fg_dark },
    WinBarNC = { fg = c.muted },
    Title = { fg = c.accent, bold = true },
    WildMenu = { link = "PmenuSel" },
    SpellBad = { sp = c.red, undercurl = true },
    SpellCap = { sp = c.yellow, undercurl = true },
    SpellLocal = { sp = c.cyan, undercurl = true },
    SpellRare = { sp = c.magenta, undercurl = true },
    DiffAdd = { bg = c.diff_add },
    DiffDelete = { bg = c.diff_del },
    DiffChange = { bg = c.diff_chg },
    DiffText = { bg = c.diff_txt },
    Added = { fg = c.green },
    Removed = { fg = c.red },
    Changed = { fg = c.blue },

    -- sintaxe
    Comment = { fg = c.comment, italic = true },
    Constant = { fg = c.orange },
    String = { fg = c.green },
    Character = { fg = c.green },
    Number = { fg = c.orange },
    Boolean = { fg = c.orange },
    Float = { fg = c.orange },
    Identifier = { fg = c.fg },
    Function = { fg = c.blue },
    Statement = { fg = c.magenta },
    Conditional = { fg = c.magenta },
    Repeat = { fg = c.magenta },
    Label = { fg = c.blue },
    Operator = { fg = c.cyan },
    Keyword = { fg = c.magenta },
    Exception = { fg = c.magenta },
    PreProc = { fg = c.cyan },
    Include = { fg = c.magenta },
    Define = { fg = c.magenta },
    Macro = { fg = c.red },
    PreCondit = { fg = c.cyan },
    Type = { fg = c.yellow },
    StorageClass = { fg = c.yellow },
    Structure = { fg = c.yellow },
    Typedef = { fg = c.yellow },
    Special = { fg = c.cyan },
    SpecialChar = { fg = c.cyan },
    Tag = { fg = c.blue },
    Delimiter = { fg = c.fg_dark },
    SpecialComment = { fg = c.comment },
    Debug = { fg = c.orange },
    Underlined = { underline = true },
    Bold = { bold = true },
    Italic = { italic = true },
    Error = { fg = c.red },
    Todo = { fg = c.bg, bg = c.yellow, bold = true },

    -- diagnósticos
    DiagnosticError = { fg = c.red },
    DiagnosticWarn = { fg = c.yellow },
    DiagnosticInfo = { fg = c.blue },
    DiagnosticHint = { fg = c.cyan },
    DiagnosticOk = { fg = c.green },
    DiagnosticVirtualTextError = { fg = c.red, bg = tint(c.red) },
    DiagnosticVirtualTextWarn = { fg = c.yellow, bg = tint(c.yellow) },
    DiagnosticVirtualTextInfo = { fg = c.blue, bg = tint(c.blue) },
    DiagnosticVirtualTextHint = { fg = c.cyan, bg = tint(c.cyan) },
    DiagnosticUnderlineError = { sp = c.red, undercurl = true },
    DiagnosticUnderlineWarn = { sp = c.yellow, undercurl = true },
    DiagnosticUnderlineInfo = { sp = c.blue, undercurl = true },
    DiagnosticUnderlineHint = { sp = c.cyan, undercurl = true },
    DiagnosticUnnecessary = { fg = c.muted },
    DiagnosticDeprecated = { strikethrough = true },

    -- LSP
    LspReferenceText = { bg = c.bg_light },
    LspReferenceRead = { bg = c.bg_light },
    LspReferenceWrite = { bg = c.bg_light, underline = true },
    LspSignatureActiveParameter = { fg = c.orange, bold = true },
    LspCodeLens = { fg = c.comment },
    LspInlayHint = { fg = c.muted, bg = tint(c.muted), italic = true },
    LspInfoBorder = { link = "FloatBorder" },

    -- Treesitter
    ["@variable"] = { fg = c.fg },
    ["@variable.builtin"] = { fg = c.red },
    ["@variable.parameter"] = { fg = c.fg_light, italic = true },
    ["@variable.member"] = { fg = c.cyan },
    ["@constant"] = { link = "Constant" },
    ["@constant.builtin"] = { fg = c.orange, bold = true },
    ["@constant.macro"] = { link = "Macro" },
    ["@module"] = { fg = c.yellow },
    ["@label"] = { link = "Label" },
    ["@string"] = { link = "String" },
    ["@string.escape"] = { fg = c.magenta },
    ["@string.regexp"] = { fg = c.cyan },
    ["@string.special"] = { fg = c.cyan },
    ["@string.special.url"] = { fg = c.blue, underline = true },
    ["@character"] = { link = "Character" },
    ["@number"] = { link = "Number" },
    ["@boolean"] = { link = "Boolean" },
    ["@type"] = { link = "Type" },
    ["@type.builtin"] = { fg = c.yellow, italic = true },
    ["@attribute"] = { fg = c.cyan },
    ["@property"] = { fg = c.cyan },
    ["@function"] = { link = "Function" },
    ["@function.builtin"] = { fg = c.cyan },
    ["@function.macro"] = { link = "Macro" },
    ["@function.method"] = { fg = c.blue },
    ["@constructor"] = { fg = c.yellow },
    ["@operator"] = { link = "Operator" },
    ["@keyword"] = { link = "Keyword" },
    ["@keyword.function"] = { fg = c.magenta },
    ["@keyword.return"] = { fg = c.magenta, italic = true },
    ["@keyword.import"] = { link = "Include" },
    ["@keyword.exception"] = { link = "Exception" },
    ["@punctuation.delimiter"] = { link = "Delimiter" },
    ["@punctuation.bracket"] = { fg = c.fg_dark },
    ["@punctuation.special"] = { fg = c.cyan },
    ["@comment"] = { link = "Comment" },
    ["@comment.todo"] = { link = "Todo" },
    ["@comment.error"] = { fg = c.bg, bg = c.red },
    ["@comment.warning"] = { fg = c.bg, bg = c.yellow },
    ["@comment.note"] = { fg = c.bg, bg = c.blue },
    ["@tag"] = { fg = c.blue },
    ["@tag.attribute"] = { fg = c.cyan },
    ["@tag.delimiter"] = { fg = c.fg_dark },
    ["@markup.heading"] = { fg = c.accent, bold = true },
    ["@markup.strong"] = { bold = true },
    ["@markup.italic"] = { italic = true },
    ["@markup.strikethrough"] = { strikethrough = true },
    ["@markup.link"] = { fg = c.blue },
    ["@markup.link.url"] = { fg = c.blue, underline = true },
    ["@markup.raw"] = { fg = c.green },
    ["@markup.list"] = { fg = c.orange },
    ["@markup.quote"] = { fg = c.fg_dark, italic = true },
    ["@diff.plus"] = { link = "Added" },
    ["@diff.minus"] = { link = "Removed" },
    ["@diff.delta"] = { link = "Changed" },
    ["@lsp.type.namespace"] = { link = "@module" },
    ["@lsp.type.parameter"] = { link = "@variable.parameter" },
    ["@lsp.type.property"] = { link = "@property" },
    ["@lsp.type.enumMember"] = { link = "@constant" },
    ["@lsp.type.interface"] = { fg = c.yellow, italic = true },
    ["@lsp.typemod.variable.readonly"] = { fg = c.orange },

    -- gitsigns
    GitSignsAdd = { fg = c.green },
    GitSignsChange = { fg = c.blue },
    GitSignsDelete = { fg = c.red },
    GitSignsCurrentLineBlame = { fg = c.muted, italic = true },

    -- telescope
    TelescopeNormal = { link = "NormalFloat" },
    TelescopeBorder = { link = "FloatBorder" },
    TelescopeTitle = { link = "FloatTitle" },
    TelescopeSelection = { link = "PmenuSel" },
    TelescopeMatching = { fg = c.accent, bold = true },
    TelescopePromptPrefix = { fg = c.accent },

    -- snacks
    SnacksNormal = { link = "NormalFloat" },
    SnacksPicker = { link = "NormalFloat" },
    SnacksPickerBorder = { link = "FloatBorder" },
    SnacksPickerTitle = { link = "FloatTitle" },
    SnacksPickerMatch = { fg = c.accent, bold = true },
    SnacksPickerSelected = { fg = c.magenta },
    SnacksPickerDir = { fg = c.fg_dark },
    SnacksIndent = { fg = c.bg_light },
    SnacksIndentScope = { fg = c.border },
    SnacksDashboardHeader = { fg = c.accent },
    SnacksDashboardKey = { fg = c.orange },
    SnacksDashboardDesc = { fg = c.fg },
    SnacksDashboardIcon = { fg = c.blue },
    SnacksNotifierInfo = { fg = c.blue },
    SnacksNotifierWarn = { fg = c.yellow },
    SnacksNotifierError = { fg = c.red },

    -- blink.cmp
    BlinkCmpMenu = { link = "Pmenu" },
    BlinkCmpMenuBorder = { link = "FloatBorder" },
    BlinkCmpMenuSelection = { link = "PmenuSel" },
    BlinkCmpLabelMatch = { fg = c.accent, bold = true },
    BlinkCmpLabelDeprecated = { fg = c.muted, strikethrough = true },
    BlinkCmpKind = { fg = c.blue },
    BlinkCmpDoc = { link = "NormalFloat" },
    BlinkCmpDocBorder = { link = "FloatBorder" },
    BlinkCmpGhostText = { fg = c.muted, italic = true },

    -- noice / notify
    NoiceCmdlinePopupBorder = { fg = c.accent },
    NoiceCmdlineIcon = { fg = c.accent },
    NoiceCmdlinePopupTitle = { fg = c.accent },
    NotifyBackground = { bg = c.bg_dark },
    NotifyERRORBorder = { fg = c.red }, NotifyERRORIcon = { fg = c.red }, NotifyERRORTitle = { fg = c.red },
    NotifyWARNBorder = { fg = c.yellow }, NotifyWARNIcon = { fg = c.yellow }, NotifyWARNTitle = { fg = c.yellow },
    NotifyINFOBorder = { fg = c.blue }, NotifyINFOIcon = { fg = c.blue }, NotifyINFOTitle = { fg = c.blue },
    NotifyDEBUGBorder = { fg = c.muted }, NotifyDEBUGIcon = { fg = c.muted }, NotifyDEBUGTitle = { fg = c.muted },
    NotifyTRACEBorder = { fg = c.magenta }, NotifyTRACEIcon = { fg = c.magenta }, NotifyTRACETitle = { fg = c.magenta },

    -- which-key
    WhichKey = { fg = c.cyan },
    WhichKeyGroup = { fg = c.blue },
    WhichKeyDesc = { fg = c.magenta },
    WhichKeySeparator = { fg = c.comment },
    WhichKeyNormal = { link = "NormalFloat" },
    WhichKeyBorder = { link = "FloatBorder" },

    -- trouble
    TroubleNormal = { fg = c.fg, bg = c.bg_dark },
    TroubleNormalNC = { link = "TroubleNormal" },
    TroubleText = { fg = c.fg },
    TroubleCount = { fg = c.magenta, bg = c.bg_light },

    -- render-markdown
    RenderMarkdownH1Bg = { bg = tint(c.accent) }, RenderMarkdownH1 = { fg = c.accent, bold = true },
    RenderMarkdownH2Bg = { bg = tint(c.yellow) }, RenderMarkdownH2 = { fg = c.yellow, bold = true },
    RenderMarkdownH3Bg = { bg = tint(c.green) }, RenderMarkdownH3 = { fg = c.green, bold = true },
    RenderMarkdownH4Bg = { bg = tint(c.cyan) }, RenderMarkdownH4 = { fg = c.cyan, bold = true },
    RenderMarkdownH5Bg = { bg = tint(c.magenta) }, RenderMarkdownH5 = { fg = c.magenta, bold = true },
    RenderMarkdownH6Bg = { bg = tint(c.orange) }, RenderMarkdownH6 = { fg = c.orange, bold = true },
    RenderMarkdownCode = { bg = c.bg_dark },
    RenderMarkdownCodeInline = { fg = c.green, bg = c.bg_dark },
    RenderMarkdownBullet = { fg = c.orange },
    RenderMarkdownTableHead = { fg = c.accent },
    RenderMarkdownTableRow = { fg = c.fg_dark },

    -- dropbar
    DropBarMenuNormalFloat = { link = "NormalFloat" },
    DropBarMenuHoverEntry = { link = "PmenuSel" },
    DropBarIconUISeparator = { fg = c.muted },

    -- neogit / diffview / fugit2
    NeogitBranch = { fg = c.magenta, bold = true },
    NeogitRemote = { fg = c.green, bold = true },
    NeogitHunkHeader = { fg = c.fg, bg = c.bg_light, bold = true },
    NeogitHunkHeaderHighlight = { fg = c.accent, bg = c.bg_light, bold = true },
    NeogitDiffAdd = { fg = c.green, bg = c.diff_add },
    NeogitDiffDelete = { fg = c.red, bg = c.diff_del },
    NeogitDiffAddHighlight = { fg = c.green, bg = c.diff_add },
    NeogitDiffDeleteHighlight = { fg = c.red, bg = c.diff_del },
    NeogitDiffContextHighlight = { bg = c.line },
    NeogitSectionHeader = { fg = c.accent, bold = true },
    DiffviewFilePanelTitle = { fg = c.accent, bold = true },
    DiffviewFilePanelCounter = { fg = c.magenta },
    DiffviewFolderSign = { fg = c.blue },

    -- mini.*
    MiniIconsAzure = { fg = c.blue }, MiniIconsBlue = { fg = c.blue }, MiniIconsCyan = { fg = c.cyan },
    MiniIconsGreen = { fg = c.green }, MiniIconsGrey = { fg = c.fg_dark }, MiniIconsOrange = { fg = c.orange },
    MiniIconsPurple = { fg = c.magenta }, MiniIconsRed = { fg = c.red }, MiniIconsYellow = { fg = c.yellow },
    MiniSurround = { link = "IncSearch" },
    MiniHipatternsFixme = { fg = c.bg, bg = c.red, bold = true },
    MiniHipatternsHack = { fg = c.bg, bg = c.yellow, bold = true },
    MiniHipatternsTodo = { fg = c.bg, bg = c.blue, bold = true },
    MiniHipatternsNote = { fg = c.bg, bg = c.green, bold = true },

    -- flash
    FlashLabel = { fg = c.bg, bg = c.magenta, bold = true },
    FlashMatch = { fg = c.cyan, bg = c.bg_light },
    FlashCurrent = { fg = c.bg, bg = c.orange },
    FlashBackdrop = { fg = c.muted },

    -- oil
    OilDir = { fg = c.blue, bold = true },
    OilDirIcon = { fg = c.blue },
    OilCreate = { fg = c.green },
    OilDelete = { fg = c.red },
    OilMove = { fg = c.yellow },
    OilCopy = { fg = c.cyan },

    -- nvim-dap / dap-ui
    DapBreakpoint = { fg = c.red },
    DapStopped = { fg = c.green },
    DapStoppedLine = { bg = tint(c.green) },
    DapUIScope = { fg = c.blue, bold = true },
    DapUIType = { fg = c.magenta },
    DapUIDecoration = { fg = c.blue },
    DapUIThread = { fg = c.green },
    DapUIStoppedThread = { fg = c.cyan },
    DapUISource = { fg = c.magenta },
    DapUILineNumber = { fg = c.cyan },
    DapUIFloatBorder = { link = "FloatBorder" },
    DapUIWatchesEmpty = { fg = c.red },
    DapUIWatchesValue = { fg = c.green },
    DapUIWatchesError = { fg = c.red },
    DapUIBreakpointsPath = { fg = c.cyan },
    DapUIBreakpointsInfo = { fg = c.green },
    DapUIBreakpointsCurrentLine = { fg = c.green, bold = true },

    -- treesitter-context / ufo / outline / undotree
    TreesitterContext = { bg = c.bg_dark },
    TreesitterContextLineNumber = { fg = c.accent, bg = c.bg_dark },
    TreesitterContextBottom = { underline = true, sp = c.bg_light },
    UfoFoldedBg = { bg = c.bg_light },
    UfoFoldedFg = { fg = c.fg_dark },
    OutlineCurrent = { fg = c.accent, bold = true },
    UndotreeNode = { fg = c.blue },
    UndotreeNodeCurrent = { fg = c.accent, bold = true },

    -- lazy / mason
    LazyH1 = { fg = c.bg, bg = c.accent, bold = true },
    LazyButton = { fg = c.fg, bg = c.bg_light },
    LazyButtonActive = { fg = c.bg, bg = c.accent, bold = true },
    LazySpecial = { fg = c.blue },
    MasonHeader = { fg = c.bg, bg = c.accent, bold = true },
    MasonHighlight = { fg = c.blue },
    MasonHighlightBlockBold = { fg = c.bg, bg = c.accent, bold = true },
    MasonMuted = { fg = c.muted },

    -- harpoon / colorful-winsep / beacon / yanky / grug-far
    HarpoonWindow = { link = "NormalFloat" },
    HarpoonBorder = { link = "FloatBorder" },
    ColorfulWinSep = { fg = c.accent },
    Beacon = { bg = c.accent },
    YankyPut = { link = "Visual" },
    YankyYanked = { link = "IncSearch" },
    GrugFarResultsMatch = { link = "IncSearch" },

    -- dressing / nui
    NuiBorder = { link = "FloatBorder" },
  }

  -- cores do :terminal
  local term = {
    p.bg, p.red, p.green, p.yellow, p.blue, p.magenta, p.cyan, p.fg,
    p.muted, p.bright_red, p.bright_green, p.bright_yellow, p.bright_blue, p.bright_magenta, p.bright_cyan, p.bright_fg,
  }
  return g, term
end

function M.apply(p)
  local groups, term = M.groups(p)
  for name, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, name, spec)
  end
  for i, col in ipairs(term) do
    vim.g["terminal_color_" .. (i - 1)] = col
  end
end

return M
