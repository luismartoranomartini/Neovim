-- =========================================================
-- lua/martini/utils/floating.lua
-- Janela flutuante: centralizada, com 80% da tela por padrão.
--
-- Uso:
--   local float = require("martini.utils.floating")
--   float.open()                                  -- 80% x 80%, centralizada
--   float.open({ width = 100, height = 30 })      -- tamanho em colunas/linhas
--   float.open({ width = 0.5, height = 0.5 })     -- valor entre 0 e 1 = fração da tela
--   float.open({ buf = vim.api.nvim_get_current_buf() })  -- mostra um buffer existente
--
--   float.open({ terminal = true })               -- shell dentro da janela (fecha ao sair do shell)
--
-- Opções (todas opcionais): width, height, buf, border, title, terminal.
-- Retorna: buf, win.
-- =========================================================
local M = {}

-- Converte a medida pedida em colunas/linhas.
-- nil -> 80% do total; 0 < n <= 1 -> fração do total; n > 1 -> valor absoluto.
-- Nunca passa do tamanho da tela.
local function resolver(valor, total)
  local n
  if valor == nil then
    n = total * 0.8
  elseif valor > 0 and valor <= 1 then
    n = total * valor
  else
    n = valor
  end
  return math.max(1, math.min(math.floor(n), total))
end

function M.open(opts)
  opts = opts or {}

  -- Área útil do editor (sem a linha de comando).
  local tela_w = vim.o.columns
  local tela_h = vim.o.lines - vim.o.cmdheight

  local width = resolver(opts.width, tela_w)
  local height = resolver(opts.height, tela_h)

  local buf = opts.buf
  if not (buf and vim.api.nvim_buf_is_valid(buf)) then
    buf = vim.api.nvim_create_buf(false, true) -- não listado, scratch
  end

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((tela_h - height) / 2),
    col = math.floor((tela_w - width) / 2),
    style = "minimal",
    border = opts.border or "rounded",
    title = opts.title,
    title_pos = opts.title and "center" or nil,
  })

  -- "q" fecha a janela (só neste buffer).
  vim.keymap.set("n", "q", function()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end, { buffer = buf, nowait = true, desc = "Fechar janela flutuante" })

  -- Terminal flutuante: abre o shell do usuário dentro da janela e fecha a
  -- janela quando o shell termina (exit / Ctrl-d).
  if opts.terminal then
    vim.api.nvim_win_call(win, function()
      vim.fn.jobstart(vim.o.shell, { term = true })
    end)
    vim.api.nvim_create_autocmd("TermClose", {
      buffer = buf,
      once = true,
      callback = function()
        vim.schedule(function()
          if vim.api.nvim_win_is_valid(win) then
            vim.api.nvim_win_close(win, true)
          end
          if vim.api.nvim_buf_is_valid(buf) then
            vim.api.nvim_buf_delete(buf, { force = true })
          end
        end)
      end,
    })
    vim.cmd("startinsert")
  end

  return buf, win
end

return M
