-- =========================================================
-- lua/martini/plugins/treesitter.lua
-- Highlights específicos de Go (verbos de printf, ações de template)
-- ficam em languages/go.lua — aqui só o genérico.
-- Treesitter — API nova (branch "main" do nvim-treesitter). O módulo
-- "nvim-treesitter.configs" foi REMOVIDO na reescrita de 2024; não
-- existe mais ensure_installed/highlight.enable via configs.setup().
-- install() baixa e compila os parsers (idempotente), e o highlight
-- é ativado manualmente por buffer via vim.treesitter.start() no
-- autocmd FileType logo abaixo.
--
-- LISTA REDUZIDA (set/2026) ao que é realmente usado: Go, JS/TS/TSX
-- (web), C, HTML/CSS (templates Go + front-end), Lua (edição da
-- própria config), YAML (docker-compose, CI, configs). Removido:
-- python (fora do escopo atual).
--
-- SAFE_REQUIRE (09/09/2026): o pcall do install() foi trocado por
-- utils/safe_require.lua (ver nota completa em plugins/editing.lua).
-- O pcall(vim.treesitter.start, ...) no autocmd FileType NÃO mudou —
-- não é um caso de "plugin ausente", é uma chamada defensiva de API
-- por buffer (pode falhar legitimamente se o parser daquele filetype
-- específico ainda não terminou de compilar), categoria diferente do
-- que safe_require resolve.
-- =========================================================

local safe_require = require("martini.utils.safe_require")

-- CORREÇÃO (01/10/2026): parser ≠ filetype. "tsx" é nome de PARSER; o
-- filetype de .tsx é "typescriptreact" (e de .jsx, "javascriptreact"),
-- então o autocmd com pattern = "tsx" nunca disparava nesses arquivos.
-- Agora a lista de parsers (install) e a de filetypes (autocmd) são
-- separadas. "cpp" adicionado: clangd/clang-format já cobriam C++, mas
-- faltava o parser.
-- (01/10/2026) + markdown/markdown_inline (a integração de markdown do
-- image.nvim depende do parser), json, bash e gomod.
local ts_langs = {
  "lua", "javascript", "typescript", "tsx", "go", "gomod", "c", "cpp",
  "html", "css", "yaml", "json", "bash", "markdown", "markdown_inline", "python", "java", "rust", "c_sharp",
}

local ts_filetypes = {
  "lua", "javascript", "javascriptreact", "typescript", "typescriptreact",
  "go", "gomod", "c", "cpp", "html", "css", "yaml", "json", "sh", "bash",
  "markdown", "python", "java", "rust", "cs",
}

safe_require("nvim-treesitter", function(nvim_treesitter)
  nvim_treesitter.install(ts_langs)
end, "parsers do Treesitter (highlight de sintaxe)")

-- Força o início do Treesitter highlight ao abrir arquivos.
-- Necessário no 0.12 onde não existe mais highlight={enable=true}.
vim.api.nvim_create_autocmd("FileType", {
  pattern = ts_filetypes,
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})
