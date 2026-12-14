-- =========================================================
-- lua/martini/config/keymaps.lua
-- Atalhos globais de teclado
-- GRAMÁTICA: <leader> + [DOMÍNIO] + [VERBO]
-- 1ª letra depois do <leader> = DOMÍNIO (o quê)
-- 2ª letra = VERBO (a ação dentro do domínio)
--   b → buffers          f → find/arquivos (LSP + gf/fn)
--   g → Go
--   d → debug             r → run (code_runner)
--   h → HTTP (kulala)     t → terminal
--   v → Git (Neogit)
--   o → overlay (janela flutuante, utils/floating.lua)
--   z → harpoon (arquivos marcados, lazy.lua)
-- Sem maiúsculas nos atalhos <leader> (ergonômico — fácil de errar
-- sob pressão). gd/K/[d/]d (LSP) ficam FORA dessa gramática de
-- propósito — convenção universal do ecossistema Neovim.
--
-- REDUÇÃO (set/2026): <leader>ff/<leader>fg (busca nativa via
-- :find/:grep) removidos daqui — o telescope (plugins/finder.lua,
-- <leader>ff/<leader>fg) cobre os dois casos com preview visual, e manter
-- os dois caminhos era duplicidade sem propósito real. Os comandos
-- :find/:grep continuam disponíveis via linha de comando (ver
-- config/options.lua), só sem atalho <leader> dedicado.
--
-- NETRW → OIL (09/09/2026): <leader>e trocou de ":Lexplore" (netrw)
-- pra ":Oil" (stevearc/oil.nvim, plugins/oil.lua) — netrw saiu de
-- cena por completo, ver notas em lazy.lua e plugins/oil.lua.
-- IMPORTANTE: o keymap real de <leader>e agora é registrado DENTRO
-- de plugins/oil.lua (setup do plugin), não aqui — cada plugin
-- registra seus próprios keymaps de invocação junto do setup(),
-- mesmo padrão já usado por <leader>fd (dashboard, ver abaixo) e
-- pelos atalhos de debug (ver dbg() mais abaixo neste arquivo).
--
-- PENDENTE (09/09/2026): <leader>n/<leader>w abaixo criam/fecham
-- TABPAGES nativas — mas a tabline agora (config/tabline.lua) lista
-- BUFFERS, não tabpages. Os dois continuam funcionando sem erro,
-- só não geram mais "aba nova" na tabline visível. Decidir depois se
-- isso fica assim, muda de gramática, ou os dois somem.
--
-- NEOGIT (23/09/2026): <leader>v abre a interface Git interativa
-- (plugins/neogit.lua) — domínio novo na gramática. Isso colidia com
-- <leader>vs (terminal split vertical, fora da gramática até então,
-- "v" solto de "vertical"): os dois <leader>v... coexistiam sem
-- relação nenhuma. Corrigido movendo o terminal vertical pra
-- <leader>ts, dentro do domínio "t" (Terminal) que já existia em
-- <leader>t (split horizontal) — "s" de "split", mesmo padrão de
-- verbo+domínio do resto do arquivo. <leader>v fica livre e sem
-- ambiguidade pro Neogit.
-- =========================================================

local path = require("martini.utils.path")
local terminal = require("martini.utils.terminal")

-- ── Arquivos e navegação ─────────────────────────────────
vim.keymap.set("n", "<leader>n", ":tabnew<CR>", { desc = "Nova tabpage" })
vim.keymap.set("n", "<leader>w", ":tabclose<CR>", { desc = "Fechar aba atual" })

-- <leader>e (explorador de arquivos) é registrado em plugins/oil.lua,
-- junto do setup do oil.nvim — ver nota "NETRW → OIL" acima.

-- Cria/abre arquivo sob o cursor em nova aba (ver utils/path.lua)
vim.keymap.set("n", "gf", path.goto_or_create, { desc = "Criar/Abrir arquivo sob o cursor (relativo à pasta atual)" })

-- Comando explícito de "novo arquivo", separado do gf (que continua
-- semanticamente "go to file"). Agrupado sob <leader>f = domínio Find.
vim.keymap.set("n", "<leader>fn", path.new_file, { desc = "Find: novo arquivo (com mkdir -p)" })

-- Reabre o dashboard (snacks.nvim) a qualquer momento, sem precisar
-- fechar o Neovim e abrir de novo.
vim.keymap.set("n", "<leader>fd", function()
  Snacks.dashboard()
end, { desc = "Find: abrir dashboard" })

-- ── Buffers ───────────────────────────────────────────────
vim.keymap.set("n", "<leader>bd", ":bd<CR>", { desc = "Fechar buffer" })
vim.keymap.set("n", "<leader>bx", ":bd!<CR>", { desc = "Fechar buffer (forçado)" })

-- ]b/[b (09/09/2026): navega entre buffers — mesma lógica de ficar
-- FORA da gramática <leader>+domínio+verbo que já vale pra gd/K/[d/]d
-- (convenção universal do ecossistema Neovim, ver cabeçalho). Motivo
-- de existir agora: a tabline (config/tabline.lua) lista buffers
-- como abas, mas só clique de mouse trocava de buffer até aqui —
-- isso dá um caminho de teclado equivalente.
vim.keymap.set("n", "]b", ":bnext<CR>", { desc = "Próximo buffer" })
vim.keymap.set("n", "[b", ":bprevious<CR>", { desc = "Buffer anterior" })

-- ── Terminal ──────────────────────────────────────────────
vim.keymap.set("n", "<leader>t", terminal.open_horizontal, { desc = "Abrir terminal (split horizontal)" })
vim.keymap.set("n", "<leader>ts", terminal.open_vertical, { desc = "Abrir terminal (split vertical)" })
vim.keymap.set("n", "<C-t>", terminal.toggle, { desc = "Toggle terminal" })

vim.keymap.set("t", "<Esc>", "<C-\\><C-n>", { desc = "Sair do modo terminal" })
vim.keymap.set("t", "<C-w>", "<C-\\><C-n><C-w>", { desc = "Navegar splits de dentro do terminal" })
vim.keymap.set("t", "<C-q>", "<C-\\><C-n><C-w>q", { desc = "Fechar terminal" })
vim.keymap.set("t", "<C-t>", "<C-\\><C-n><C-w>q", { desc = "Fechar terminal com Ctrl+t" })

-- ── Janela flutuante (utils/floating.lua) ────────────────
-- <leader>of abre uma janela flutuante vazia, centralizada, com 80% da tela.
-- :Float aceita largura e altura opcionais: ":Float", ":Float 100 30"
-- (colunas e linhas) ou ":Float 0.5 0.5" (fração da tela).
vim.keymap.set("n", "<leader>of", function()
  require("martini.utils.floating").open()
end, { desc = "Overlay: janela flutuante" })
vim.api.nvim_create_user_command("Float", function(opts)
  local largura, altura = tonumber(opts.fargs[1]), tonumber(opts.fargs[2])
  require("martini.utils.floating").open({ width = largura, height = altura })
end, { nargs = "*", desc = "Janela flutuante: :Float [largura altura]" })

-- Terminal flutuante: <leader>ot ou :FloatTerm [largura altura]. Dentro dele, <Esc>
-- sai do modo terminal (mapeado acima) e "q" fecha a janela (no modo normal).
vim.keymap.set("n", "<leader>ot", function()
  require("martini.utils.floating").open({ terminal = true })
end, { desc = "Overlay: terminal flutuante" })
vim.api.nvim_create_user_command("FloatTerm", function(opts)
  local largura, altura = tonumber(opts.fargs[1]), tonumber(opts.fargs[2])
  require("martini.utils.floating").open({ terminal = true, width = largura, height = altura })
end, { nargs = "*", desc = "Terminal flutuante: :FloatTerm [largura altura]" })

-- ── Debug (nvim-dap / dap-ui) ─────────────────────────────
-- Carregado sob demanda: martini.plugins.debug.setup() só roda
-- dapui/dap-go/codelldb na PRIMEIRA ação de debug, não no boot.
local function dbg()
  require("martini.plugins.debug").setup()
  return require("dap")
end

-- Teclas de função — convenção universal de debugger (VSCode, JetBrains, etc.)
vim.keymap.set("n", "<F5>", function()
  dbg().continue()
end, { desc = "Debug: continuar / iniciar" })
vim.keymap.set("n", "<F10>", function()
  dbg().step_over()
end, { desc = "Debug: passo sobre (step over)" })
vim.keymap.set("n", "<F11>", function()
  dbg().step_into()
end, { desc = "Debug: passo para dentro (step into)" })
vim.keymap.set("n", "<F12>", function()
  dbg().step_out()
end, { desc = "Debug: passo para fora (step out)" })

-- Aliases <leader>d* — mesmas ações, para quem prefere não tirar a mão
-- da home row / não decorar teclas de função.
vim.keymap.set("n", "<leader>db", function()
  dbg().toggle_breakpoint()
end, { desc = "Debug: breakpoint (linha atual)" })
vim.keymap.set("n", "<leader>dx", function()
  dbg().clear_breakpoints()
end, { desc = "Debug: limpar TODOS os breakpoints" })
vim.keymap.set("n", "<leader>dc", function()
  dbg().continue()
end, { desc = "Debug: continuar / iniciar" })
vim.keymap.set("n", "<leader>do", function()
  dbg().step_over()
end, { desc = "Debug: passo sobre" })
vim.keymap.set("n", "<leader>di", function()
  dbg().step_into()
end, { desc = "Debug: passo para dentro" })
vim.keymap.set("n", "<leader>dk", function()
  dbg().step_out()
end, { desc = "Debug: passo para fora" })
vim.keymap.set("n", "<leader>dr", function()
  dbg().repl.open()
end, { desc = "Debug: abrir REPL" })
vim.keymap.set("n", "<leader>dt", function()
  dbg().terminate()
end, { desc = "Debug: encerrar sessão" })
vim.keymap.set("n", "<leader>du", function()
  require("martini.plugins.debug").setup()
  require("dapui").toggle()
end, { desc = "Debug: interface visual" })

-- ── Code runner ───────────────────────────────────────────
-- (29/11/2026) :RunFile em vez de :RunCode. O :RunCode olha primeiro se o
-- arquivo pertence a um "projeto" e o code_runner detecta projeto subindo
-- pastas atrás de go.mod/Cargo.toml/pom.xml/package.json (root_markers): num
-- exercício de Go dentro de uma pasta com go.mod acima, ele rodava na pasta
-- do go.mod ("no Go files"). :RunFile usa só a tabela de filetypes, que roda
-- na pasta do arquivo (plugins/runner.lua). Projeto inteiro: <leader>rp.
vim.keymap.set("n", "<leader>r", ":RunFile<CR>", { desc = "Executar arquivo atual" })
vim.keymap.set("n", "<leader>rp", ":RunProject<CR>", { desc = "Executar projeto" })
-- <leader>rc : fecha o terminal da execução. Não usa :RunClose porque ele só
-- acha o terminal pelo nome que o próprio plugin deu, e o buffer da execução
-- aparece como term://.../go. Fecha (e mata o processo de) todo terminal da aba
-- atual que NÃO seja o shell do <leader>t, ou seja, execuções do runner e dos
-- testes (<leader>gt/ga/gr).
vim.keymap.set("n", "<leader>rc", function()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "terminal" then
      local nome = vim.api.nvim_buf_get_name(buf)
      local eh_shell = nome:sub(-#vim.o.shell - 1) == ":" .. vim.o.shell
      if not eh_shell then
        pcall(vim.api.nvim_win_close, win, true)
        pcall(vim.api.nvim_buf_delete, buf, { force = true })
      end
    end
  end
end, { desc = "Fechar terminal do runner" })

-- ── Git (Neogit) ──────────────────────────────────────────
-- Interface completa (status/stage/commit/push/pull) — ver
-- plugins/neogit.lua pro setup. Uma vez dentro do status buffer, as
-- ações usam as teclas nativas do próprio Neogit (s/u stage/unstage,
-- c commit, p push, F pull...), sem precisar de mais atalhos aqui.
vim.keymap.set("n", "<leader>v", ":Neogit<CR>", { desc = "Git: abrir Neogit" })

-- ── Testes (neotest + neotest-golang) ─────────────────────
-- Domínio "u". O require("neotest") dentro de cada função faz o
-- lazy.nvim carregar o plugin na primeira vez que o atalho é usado.
vim.keymap.set("n", "<leader>us", function()
  require("neotest").run.run()
end, { desc = "Teste: rodar o mais próximo" })
vim.keymap.set("n", "<leader>uf", function()
  require("neotest").run.run(vim.fn.expand("%"))
end, { desc = "Teste: rodar arquivo" })
vim.keymap.set("n", "<leader>ua", function()
  require("neotest").run.run(vim.fn.getcwd())
end, { desc = "Teste: rodar projeto" })
vim.keymap.set("n", "<leader>ud", function()
  require("neotest").run.run({ strategy = "dap" })
end, { desc = "Teste: depurar o mais próximo" })
vim.keymap.set("n", "<leader>ux", function()
  require("neotest").run.stop()
end, { desc = "Teste: parar" })
vim.keymap.set("n", "<leader>uo", function()
  require("neotest").output.open({ enter = true })
end, { desc = "Teste: ver saída" })
vim.keymap.set("n", "<leader>up", function()
  require("neotest").summary.toggle()
end, { desc = "Teste: painel de resumo" })

-- Tolera Shift preso ao digitar ":w" / ":wq" / ":q" (vira :W, :Wq, :Q)
vim.api.nvim_create_user_command("W", "write<bang>", { bang = true })
vim.api.nvim_create_user_command("Wq", "wq<bang>", { bang = true })
vim.api.nvim_create_user_command("Q", "quit<bang>", { bang = true })

-- Mover linha(s) para baixo/cima com Alt+j / Alt+k
-- Modo normal: linha atual. Modo visual: seleção. Reajusta a indentação.
vim.keymap.set("n", "<A-j>", "<cmd>m .+1<cr>==", { desc = "Mover linha para baixo" })
vim.keymap.set("n", "<A-k>", "<cmd>m .-2<cr>==", { desc = "Mover linha para cima" })
vim.keymap.set("v", "<A-j>", ":m '>+1<cr>gv=gv", { desc = "Mover seleção para baixo" })
vim.keymap.set("v", "<A-k>", ":m '<-2<cr>gv=gv", { desc = "Mover seleção para cima" })

-- Duplicar linha(s) para baixo/cima com Alt+Shift+j / Alt+Shift+k (como Shift+Alt+↓/↑ no VS Code)
-- Modo normal: linha atual (o cursor vai para a cópia). Modo visual: seleção (continua selecionada).
vim.keymap.set("n", "<A-J>", "<cmd>t.<cr>", { desc = "Duplicar linha para baixo" })
vim.keymap.set("n", "<A-K>", "<cmd>t.-1<cr>", { desc = "Duplicar linha para cima" })
vim.keymap.set("v", "<A-J>", ":t'><cr>gv", { desc = "Duplicar seleção para baixo" })
vim.keymap.set("v", "<A-K>", ":t'<-1<cr>gv", { desc = "Duplicar seleção para cima" })
