-- =========================================================
-- lua/martini/plugins/multicursor.lua
-- Múltiplos cursores: mg979/vim-visual-multi ("VM"), trocado em
-- 09/12/2026. Antes: jake-stewart/multicursor.nvim (backup em
-- multicursor.lua.bak). Motivo: o multicursor.nvim só repete a inserção
-- nos outros cursores ao apertar <Esc>; o VM atualiza em tempo real.
--
-- DESATIVADO em 10/12/2026 (enabled = false em lazy.lua): este arquivo não
-- é carregado enquanto o spec estiver desligado; o 0.13 usa o multicursor
-- nativo (Q). Mantido só para voltar ao VM no 0.12, se precisar.
-- O spec está em lazy.lua (event VeryLazy). As variáveis g:VM_* ficam
-- no `init` de lá, porque precisam existir antes do plugin carregar.
-- Aqui só ficam os atalhos extras, para manter os de antes:
--
--   Padrão do VM (fora de sessão):
--     <C-n>            seleciona a palavra sob o cursor / próxima ocorrência
--     <C-Down>/<C-Up>  adiciona cursor abaixo/acima
--     <leader>ma       seleciona TODAS as ocorrências (via g:VM_maps)
--   Aliases criados aqui:
--     <C-j>/<C-k>      iguais a <C-Down>/<C-Up>
--     <leader>mn       igual a <C-n>
--   Dentro de uma sessão do VM (teclas padrão do plugin):
--     ] / [            próxima / anterior ocorrência (Find Next / Prev)
--     q                pula a ocorrência atual
--     Q                remove o cursor/seleção atual
--     <Tab>            alterna entre modo cursor e modo extend
--     <Esc>            sai da sessão
--
-- AVISO: em alguns terminais <C-j> é indistinguível de Enter (mesmo
-- código de controle), então o alias <C-j> pode não disparar de forma
-- confiável. <C-Down> é o caminho garantido.
-- =========================================================

local map = vim.keymap.set

-- remap = true: os destinos são mapeamentos do próprio VM, e o VM os
-- define só depois de carregar.
map("n", "<C-j>", "<C-Down>", { remap = true, desc = "Multicursor: cursor abaixo" })
map("n", "<C-k>", "<C-Up>", { remap = true, desc = "Multicursor: cursor acima" })
map("n", "<leader>mn", "<C-n>", { remap = true, desc = "Multicursor: selecionar palavra / próxima ocorrência" })
