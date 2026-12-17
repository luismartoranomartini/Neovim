-- Paleta Dark Sea (legível): derivada da Duotone Dark Sea, duas famílias (azul e verde-menta), para fundo preto.
-- Paleta anterior (Névoa): kw #7fd9e0, fn #b4cdf2, ty #9fdccf, vd #f2b895, st #c8d3e0, cm #8695a8, vr #eef2f6, es #ffd08a
-- Paleta antes dela ("F com amarelo"): kw #ffffff, fn/ty #ffd166, vd/st #fff3a3, cm #8b949e, vr #e6edf3, es #ffa657
-- Para desfazer: apague a linha require("martini.config.paleta") no topo de colors.lua
local c = {
  kw = "#769dca", -- keywords (type, struct, func...): azul (uno-3 clareado)
  fn = "#FAF884", -- funções (nome e chamada): amarelo claro, escolhido por você em 10/12/2026; antes ciano #56c8e6 e, antes, azul #88b4e7 (parecido demais com as keywords #769dca)
  ty = "#32ae85", -- tipos: verde-menta escuro (duo-2)
  vd = "#34febb", -- números e constantes: verde-menta (duo-1)
  st = "#ffffff", -- strings (texto entre aspas): branco, em itálico (13/12/2026; antes verde-menta #34febb)
  cm = "#7088a3", -- comentários: cinza-azulado (uno-4 clareado)
  vr = "#d6e9ff", -- variáveis: azul quase branco (uno-1), em itálico
  es = "#ffa657", -- escapes (\n, \t): laranja, em negrito (13/12/2026; antes cinza-prata #b8c4d0, parecido demais com o branco das strings)
  ev = "#34febb", -- verbos do printf (%d, %s, %v): verde-menta, em negrito (13/12/2026; antes ciano #74d3e0)
  emb = "#769dca", -- campo embutido de struct (Casa dentro de Dono), em itálico
}

-- Lista de pares {cor, grupos}: cores repetidas (ty, vd e st) não podem ser chaves de tabela.
local grupos = {
  {
    c.kw,
    {
      "Keyword",
      "Statement",
      "Conditional",
      "Repeat",
      "Exception",
      "Operator",
      "PreProc",
      "@keyword",
      "@keyword.function",
      "@keyword.return",
      "@keyword.conditional",
      "@keyword.repeat",
      "@keyword.import",
      "@keyword.operator",
      "@keyword.type",
      "@keyword.modifier",
      "@keyword.exception",
      "@operator",
    },
  },
  {
    c.fn,
    {
      "Function",
      "@function",
      "@function.call",
      "@function.method",
      "@function.method.call",
      "@function.builtin",
      "@lsp.type.function",
      "@lsp.type.method",
    },
  },
  {
    c.ty,
    {
      "Type",
      "@type",
      "@type.builtin",
      "@type.definition",
      "@constructor",
      "@lsp.type.type",
      "@lsp.type.class",
      "@lsp.type.struct",
      "@lsp.type.enum",
      "@lsp.type.interface",
      "@lsp.typemod.type.defaultLibrary",
      "@lsp.typemod.typeAlias.defaultLibrary",
      "TypeInt",
      "TypeString",
      "TypeBool",
      "TypeFloat",
      "TypeError",
      "TypeByteRune",
    },
  },
  {
    c.vd,
    {
      "Number",
      "Float",
      "Boolean",
      "Constant",
      "Character",
      "@number",
      "@number.float",
      "@boolean",
      "@constant",
      "@constant.builtin",
    },
  },
  { c.cm, { "Comment", "@comment" } },
  { c.vr, { "Identifier", "@variable", "@variable.parameter", "@variable.member", "@property" } },
  { c.es, { "@string.escape", "Special" } },
  { c.ev, { "PrintfVerb" } },
}

local function aplicar()
  for _, par in ipairs(grupos) do
    local cor, lista = par[1], par[2]
    for _, g in ipairs(lista) do
      -- Palavras-chave (func, if, return, type...) em negrito e itálico; operadores (=, ==, :=) ficam normais.
      local palavra_chave = (cor == c.kw) and not g:find("perator")
      vim.api.nvim_set_hl(0, g, {
        fg = cor,
        italic = (cor == c.vr or cor == c.ty or palavra_chave),
        bold = (g == "@string.escape" or g == "PrintfVerb" or palavra_chave),
      })
    end
  end
  for _, g in ipairs({ "String", "@string" }) do
    vim.api.nvim_set_hl(0, g, { fg = c.st, italic = true })
  end
  vim.api.nvim_set_hl(0, "MartiniCampoEmbutido", { fg = c.emb, italic = true })
  -- Cursor: bloco laranja (#ff8c1a) com letra preta, para destacar sobre o fundo transparente (wallpaper) e do texto claro.
  -- O omtheme define #c0c0da sobre #141418, que some no wallpaper escuro.
  for _, g in ipairs({ "Cursor", "lCursor", "CursorIM" }) do
    vim.api.nvim_set_hl(0, g, { fg = "#15161e", bg = "#c0caf5", bold = true })
  end
  vim.api.nvim_set_hl(0, "@lsp.type.string", {})
  vim.api.nvim_set_hl(0, "@lsp.type.variable", {})
  vim.api.nvim_set_hl(0, "@lsp.type.parameter", {})
end
aplicar()

local g = vim.api.nvim_create_augroup("martini_paleta", { clear = true })
vim.api.nvim_create_autocmd({ "ColorScheme", "VimEnter" }, { group = g, callback = aplicar })
vim.api.nvim_create_autocmd("LspAttach", {
  group = g,
  callback = function()
    vim.defer_fn(aplicar, 400)
  end,
})

-- Campo embutido de struct em Go (ex.: `Casa` dentro de `type Dono struct`). Ele é um tipo usado
-- como campo, e o gopls o marca como os campos comuns. Aqui, cada token semântico que cai sobre
-- um campo sem nome (field_declaration sem `name`) recebe o grupo MartiniCampoEmbutido.
vim.api.nvim_create_autocmd("LspTokenUpdate", {
  group = g,
  callback = function(args)
    if vim.bo[args.buf].filetype ~= "go" then
      return
    end
    local token = args.data.token
    local ok, no = pcall(vim.treesitter.get_node, { bufnr = args.buf, pos = { token.line, token.start_col } })
    if not ok or not no or no:type() ~= "type_identifier" then
      return
    end
    local pai = no:parent()
    if pai and pai:type() == "qualified_type" then
      pai = pai:parent()
    end
    if pai and pai:type() == "field_declaration" and #pai:field("name") == 0 then
      vim.lsp.semantic_tokens.highlight_token(token, args.buf, args.data.client_id, "MartiniCampoEmbutido")
    end
  end,
})
