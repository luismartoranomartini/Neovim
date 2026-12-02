-- =========================================================
-- lua/martini/languages/java.lua
-- Tudo que é específico de Java, consolidado num único lugar
-- (mesmo padrão de languages/go.lua e languages/python.lua).
-- Interface deste módulo, consumida por outros arquivos:
--   M.runner_filetypes → lido por plugins/runner.lua (tbl_extend)
-- Tudo o resto (highlight, keymaps de teste) roda direto ao dar
-- require() neste módulo.
-- Fora daqui: LSP (jdtls) em plugins/lsp.lua, formatação
-- (google-java-format, estilo AOSP de 4 espaços) em
-- plugins/format.lua, parser em plugins/treesitter.lua.
-- Ferramentas: JDK 21 e maven (pacman), jdtls e google-java-format
-- (Mason: :MasonInstall jdtls google-java-format).
-- Debug (29/11/2026): java-debug-adapter, que roda DENTRO do jdtls como
-- bundle (init_options.bundles em plugins/lsp.lua). Instalar:
--   :MasonInstall java-debug-adapter
-- Sem o jar, o jdtls sobe normal e só o debug fica indisponível.
--   M.setup_debug() → chamado por plugins/debug.lua
-- =========================================================

local M = {}

-- =========================================================
-- Highlight: formatação do printf/String.format do Java (%d, %s,
-- %.2f, %n, %,d...). Mecanismo compartilhado, ver
-- utils/printf_highlight.lua.
-- =========================================================
require("martini.utils.printf_highlight").register("java", "bBhHsScCdoxXeEfgGaAtTn%")

-- =========================================================
-- Runner: contribuição pra tabela de filetypes do code_runner.nvim.
-- "java Arquivo.java" compila e executa na hora (modo arquivo-fonte,
-- JDK 11+). Serve pra exercícios de um arquivo só; projeto Maven
-- usa os atalhos <leader>k abaixo.
-- =========================================================
M.runner_filetypes = {
  java = "cd $dir && java $fileName",
}

-- =========================================================
-- Testes (Maven + JUnit): atalhos sob o prefixo <leader>k
-- (<leader>j é do JavaScript). Precisam de um pom.xml na pasta do
-- projeto ou acima dela.
-- =========================================================
local function rodar_mvn(args)
  local raiz = vim.fs.root(0, { "pom.xml" })
  if not raiz then
    vim.notify("pom.xml não encontrado: este atalho precisa de um projeto Maven", vim.log.levels.WARN)
    return
  end
  vim.cmd("botright new | resize 15")
  local cmd = { "mvn" }
  vim.list_extend(cmd, args)
  vim.fn.jobstart(cmd, { term = true, cwd = raiz })
end

-- <leader>kt : roda todos os testes do projeto
vim.keymap.set("n", "<leader>kt", function()
  rodar_mvn({ "test" })
end, { desc = "Java: testar projeto inteiro (mvn test)" })

-- <leader>kc : roda os testes da classe do arquivo atual
vim.keymap.set("n", "<leader>kc", function()
  local classe = vim.fn.expand("%:t:r")
  rodar_mvn({ "test", "-Dtest=" .. classe })
end, { desc = "Java: testar a classe do arquivo atual" })

-- <leader>km : roda APENAS o método de teste onde o cursor está (ou o
-- mais próximo acima). Procura "void nome(" subindo a partir do cursor.
vim.keymap.set("n", "<leader>km", function()
  local bufnr = vim.api.nvim_get_current_buf()
  local cursor_line = vim.api.nvim_win_get_cursor(0)[1]
  local metodo = nil

  for lnum = cursor_line, 1, -1 do
    local linha = vim.api.nvim_buf_get_lines(bufnr, lnum - 1, lnum, false)[1] or ""
    local nome = linha:match("void%s+([%w_]+)%s*%(")
    if nome then
      metodo = nome
      break
    end
  end

  if not metodo then
    vim.notify("Nenhum método de teste encontrado acima do cursor", vim.log.levels.WARN)
    return
  end

  local classe = vim.fn.expand("%:t:r")
  rodar_mvn({ "test", "-Dtest=" .. classe .. "#" .. metodo })
end, { desc = "Java: testar apenas o método sob o cursor" })

-- <leader>kb : compila o projeto
vim.keymap.set("n", "<leader>kb", function()
  rodar_mvn({ "compile" })
end, { desc = "Java: compilar projeto (mvn compile)" })

-- =========================================================
-- Modelo de arquivo novo: ao criar um .java vazio (inclusive um
-- arquivo vazio que o oil.nvim já gravou no disco), preenche a
-- classe com o main. O nome da classe é o nome do arquivo (o Java
-- exige isso para classes public) e o cursor cai dentro do main.
-- =========================================================
vim.api.nvim_create_autocmd({ "BufNewFile", "BufReadPost" }, {
  group = vim.api.nvim_create_augroup("martini_java_modelo", { clear = true }),
  pattern = "*.java",
  callback = function(ev)
    -- só preenche se o buffer estiver totalmente vazio
    if vim.api.nvim_buf_line_count(ev.buf) ~= 1 or vim.api.nvim_buf_get_lines(ev.buf, 0, 1, false)[1] ~= "" then
      return
    end
    local classe = vim.fn.fnamemodify(ev.file, ":t:r"):gsub("[^%w_]", "_")
    vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, {
      "public class " .. classe .. " {",
      "",
      "    public static void main(String[] args) {",
      "        ",
      "    }",
      "}",
    })
    vim.api.nvim_win_set_cursor(0, { 4, 8 })
  end,
})

-- =========================================================
-- Debug (29/11/2026): o adaptador "java" pede ao jdtls o comando
-- vscode.java.startDebugSession, que devolve a porta de um servidor
-- DAP (mesmo mecanismo do nvim-jdtls, sem precisar do plugin). A
-- configuração é de ATTACH: o programa roda com o JDWP aberto na
-- porta 5005 e o nvim-dap se conecta a ele.
--   <leader>kd : compila o arquivo atual com javac -g, roda a JVM
--                suspensa esperando o debugger e conecta sozinho.
--   F5 (manual): se você já subiu a JVM com
--                java -agentlib:jdwp=transport=dt_socket,server=y,suspend=y,address=127.0.0.1:5005 ...
-- Limitação: o atalho assume classe SEM "package" (exercícios de um
-- arquivo só). Com package, suba a JVM você mesmo e use o F5.
-- =========================================================
local PORTA_JDWP = 5005

function M.setup_debug()
  local safe_require = require("martini.utils.safe_require")
  safe_require("dap", function(dap)
    dap.adapters.java = function(callback)
      local cliente = vim.lsp.get_clients({ name = "jdtls" })[1]
      if not cliente then
        vim.notify("jdtls não está ativo: abra um arquivo .java antes de depurar", vim.log.levels.WARN)
        return
      end
      local bufnr = next(cliente.attached_buffers) or vim.api.nvim_get_current_buf()
      cliente:request("workspace/executeCommand", { command = "vscode.java.startDebugSession" }, function(err, porta)
        if err or not porta then
          vim.notify(
            "jdtls não iniciou o debug (o java-debug-adapter está instalado? :MasonInstall java-debug-adapter)",
            vim.log.levels.ERROR
          )
          return
        end
        callback({ type = "server", host = "127.0.0.1", port = porta })
      end, bufnr)
    end

    dap.configurations.java = {
      {
        type = "java",
        request = "attach",
        name = "Anexar à JVM (porta " .. PORTA_JDWP .. ")",
        hostName = "127.0.0.1",
        port = PORTA_JDWP,
      },
    }
  end, "debug de Java (F5/breakpoints em arquivos .java)")
end

vim.keymap.set("n", "<leader>kd", function()
  if vim.bo.filetype ~= "java" then
    return
  end
  local ok, dap = pcall(require, "dap")
  if not ok then
    vim.notify("nvim-dap não encontrado", vim.log.levels.WARN)
    return
  end
  -- garante que o adaptador e a configuração estejam registrados
  require("martini.plugins.debug").setup()

  local arquivo = vim.fn.expand("%:p")
  local classe = vim.fn.expand("%:t:r")
  local saida = vim.fn.tempname()
  vim.fn.mkdir(saida, "p")

  local compilacao = vim.system({ "javac", "-g", "-d", saida, arquivo }, { text = true }):wait()
  if compilacao.code ~= 0 then
    vim.notify("javac falhou:\n" .. (compilacao.stderr or ""), vim.log.levels.ERROR)
    return
  end

  vim.cmd("botright new | resize 12")
  vim.fn.jobstart({
    "java",
    "-agentlib:jdwp=transport=dt_socket,server=y,suspend=y,address=127.0.0.1:" .. PORTA_JDWP,
    "-cp",
    saida,
    classe,
  }, { term = true })
  vim.cmd("wincmd p")

  -- dá tempo da JVM abrir a porta antes de conectar
  vim.defer_fn(function()
    dap.run(dap.configurations.java[1])
  end, 1500)
end, { desc = "Java: depurar arquivo atual (javac -g + attach)" })

return M
