-- =========================================================
-- lua/martini/config/options.lua
-- Configurações de comportamento e editor (puro vim.opt/vim.g)
-- Diagnósticos ficaram em config/diagnostics.lua.
-- Ajustes específicos do netrw ficaram em config/netrw.lua (07/09/2026,
-- migração de netrw_keepdir pra lá + fix de E471).
--
-- LEADER (09/09/2026, revertido de volta pra Space): tentamos
-- vírgula pra resolver o "anda pro lado" (Space sozinho em modo
-- Normal É o comando nativo "mover um caractere pra direita" — se o
-- <leader>xx demorasse mais que o timeoutlen, o Neovim desistia de
-- esperar e executava esse Space nativo). Mas a memória muscular de
-- Space como leader já estava consolidada, e vírgula não pegou.
-- Fix de verdade dessa vez: desativa o Space nativo em modo Normal
-- (linha abaixo, <Nop>) — Space continua sendo leader normalmente,
-- só não "anda pro lado" mais nem sozinho nem por timeout. "l"
-- continua fazendo a mesma coisa (mover pra direita), então nada de
-- funcionalidade se perde — só um atalho REDUNDANTE pra ela.
-- =========================================================
vim.g.mapleader = " "
vim.keymap.set("n", "<Space>", "<Nop>", { silent = true })
vim.opt.number = true
vim.opt.relativenumber = false
vim.opt.clipboard = "unnamedplus"
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.cursorline = true
vim.opt.signcolumn = "yes"
vim.opt.scrolloff = 3 -- mantém 3 linhas de margem acima e abaixo do cursor (a tela rola antes de ele chegar no topo/rodapé)
vim.opt.fillchars = { vert = "│" }
vim.opt.colorcolumn = "120"
vim.opt.wrap = true
vim.opt.linebreak = true
vim.opt.textwidth = 120
vim.opt.termguicolors = true
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.writebackup = false
vim.opt.guifont = "FiraCode Nerd Font Mono:h11"
vim.o.completeopt = "menu,menuone,noselect"
-- Esconde a área da cmdline nativa (27/09/2026) — requisito do
-- tiny-cmdline.nvim (ver plugins/tiny-cmdline.lua), que reposiciona a
-- cmdline como janela flutuante centralizada em cima dela.
vim.opt.cmdheight = 0
-- STATUSLINE (27/09/2026): a string manual acima saiu daqui — vira
-- lualine.nvim (plugins/lualine.lua), que ja cobre branch/diagnostics/
-- filetype sem precisar montar a string 'statusline' a mao. O aviso de
-- "arquivo nao salvo" (antes vim.o.statusline aqui) foi reimplementado
-- la como componente customizado, mesma cor (DiagnosticWarn).
-- Cursor: mesmos formatos do padrão do Neovim (bloco no normal/visual, barra no
-- insert, sublinhado no replace), mas agora com o grupo "Cursor" em cada modo.
-- Sem esse "-Cursor" o Neovim não manda a cor ao terminal, e o Ghostty desenha o
-- cursor com a cor dele (a cor de paleta.lua era ignorada). Modo Terminal ("t"): barra.
vim.opt.guicursor = "n-v-c-sm:block-Cursor,i-ci-ve:ver25-Cursor,r-cr-o:hor20-Cursor,t:ver25"
-- Fold baseado em Treesitter — recolher/expandir funções e blocos com
-- za (alterna) / zc (fecha) / zo (abre) / zR (abre tudo) / zM (fecha tudo).
-- Funciona pra qualquer linguagem com parser Treesitter instalado (Go,
-- JS/TS, C etc.), sem precisar de plugin extra.
vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevel = 99 -- abre tudo por padrão ao abrir o arquivo — sem
-- isso o Neovim abre o arquivo com tudo recolhido.
-- Busca de arquivo/texto nativa (:find / :grep) — comandos sempre
-- disponíveis, mesmo sem atalho <leader> dedicado (a busca fuzzy do
-- dia a dia é telescope, ver plugins/finder.lua: <leader>ff/<leader>fg).
-- "**" faz :find buscar recursivamente a partir do diretório de
-- trabalho atual, não só na pasta do arquivo aberto.
vim.opt.path:append("**")
-- Ignora essas pastas tanto na busca de :find quanto no wildmenu de
-- autocomplete de caminho (:e <Tab>, por exemplo).
vim.opt.wildignore:append({
  "*/node_modules/*",
  "*/.git/*",
  "*/vendor/*", -- pasta padrão de dependências vendored do Go
})
-- :grep usa ripgrep se disponível no PATH (muito mais rápido que o
-- grep interno do Vim, que lê arquivo por arquivo em Vimscript).
if vim.fn.executable("rg") == 1 then
  vim.opt.grepprg = "rg --vimgrep --smart-case"
  vim.opt.grepformat = "%f:%l:%c:%m"
end
-- Quebra de linha AUTOMÁTICA (hard wrap) ao ultrapassar textwidth (100),
-- restrita a arquivos de TEXTO/PROSA — markdown, mensagens de commit,
-- texto puro, reStructuredText, AsciiDoc, LaTeX. A flag "t" do
-- formatoptions insere uma quebra de linha de verdade enquanto você
-- digita — diferente de wrap/linebreak acima, que só quebram
-- visualmente sem alterar o conteúdo do arquivo.
-- IMPORTANTE: formatoptions global é sempre sobrescrito pelos ftplugins
-- embutidos do Neovim (ex.: /usr/share/nvim/runtime/ftplugin/markdown.vim
-- roda "setlocal formatoptions=..." ao abrir o arquivo). Por isso é
-- reaplicado via autocmd FileType, que roda DEPOIS do ftplugin embutido.
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "markdown", "gitcommit", "text", "rst", "asciidoc", "tex" },
  callback = function()
    vim.opt_local.formatoptions:append("t")
  end,
})

-- Garante número de linha em arquivos normais: o dashboard (snacks) desliga
-- "number" na janela dele, e arquivos abertos ali herdavam nonumber.
vim.api.nvim_create_autocmd("BufWinEnter", {
  group = vim.api.nvim_create_augroup("martini_numero_linha", { clear = true }),
  callback = function()
    if vim.bo.buftype == "" then
      vim.wo.number = true
    end
  end,
})
