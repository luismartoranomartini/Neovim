-- =========================================================
-- lua/martini/languages/csharp.lua
-- Tudo que é específico de C#, consolidado num único lugar
-- (mesmo padrão de languages/go.lua, rust.lua e java.lua).
-- Interface deste módulo, consumida por outros arquivos:
--   M.runner_filetypes → lido por plugins/runner.lua (tbl_extend)
--   M.setup_debug()    → chamado por plugins/debug.lua dentro do
--                        setup() lazy do debugger
-- Tudo o resto (highlight, keymaps de teste) roda direto ao dar
-- require() neste módulo.
-- Fora daqui: LSP (csharp-ls) em plugins/lsp.lua, formatação
-- (csharpier) em plugins/format.lua, parser (c_sharp) em
-- plugins/treesitter.lua.
-- Ferramentas (Arch):
--   sudo pacman -S dotnet-sdk
--   dotnet tool install --global csharp-ls   (LSP)
--   :MasonInstall csharpier netcoredbg       (formatador e debugger)
-- csharp-ls fica em ~/.dotnet/tools: esse caminho precisa estar no PATH
-- (ex.: export PATH="$PATH:$HOME/.dotnet/tools" no ~/.zshrc).
-- =========================================================

local M = {}

-- Acha a raiz do projeto C# subindo a partir do arquivo atual: pasta
-- com .sln, .slnx ou .csproj.
local function raiz_dotnet(bufnr)
  return vim.fs.root(bufnr or 0, function(nome)
    return nome:match("%.slnx?$") ~= nil or nome:match("%.csproj$") ~= nil
  end)
end

-- =========================================================
-- Highlight: marcadores de formato do C#, no mesmo grupo PrintfVerb
-- e na mesma prioridade do utils/printf_highlight.lua. Dois casos:
--   1) string interpolada ($"...", $@"...", @$"..."): {nome},
--      {valor:F2}, {valor,10}, {a.b}, {(a + b)}
--   2) formato composto (Console.WriteLine("{0}", x), string.Format):
--      {0}, {1:N2}, {0,-10}
-- Aproximado (matchadd não sabe a sintaxe): o buraco precisa começar
-- com letra, dígito, _, @ ou "(" e não pode ter aspas nem ";", o que
-- deixa de fora "{ get; set; }" e blocos de código. No caso 1 só casa
-- depois de um $" aberto na mesma linha, pra não colorir inicializador
-- de array como {1, 2, 3}. {{ e }} (chaves literais) não casam.
-- =========================================================
do
  local flag = "martini_fmt_hl_cs"
  local padroes = {
    [=[\%(\%(\$@\=\|@\$\)"[^"]*\)\@<=\%({\)\@<!{[A-Za-z0-9_@(][^{}";]*}]=],
    [=[\%("[^"]*\)\@<=\%({\)\@<!{[0-9]\+\%(,-\=[0-9]\+\)\=\%(:[^{}"]*\)\=}]=],
  }

  local function aplicar()
    if vim.bo.filetype ~= "cs" or vim.w[flag] then
      return
    end
    for _, padrao in ipairs(padroes) do
      vim.fn.matchadd("PrintfVerb", padrao, 200)
    end
    vim.w[flag] = true
  end

  vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter", "WinEnter" }, {
    callback = aplicar,
  })
end

-- =========================================================
-- Runner: contribuição pra tabela de filetypes do code_runner.nvim.
-- Se houver um .csproj na pasta do arquivo ou acima: dotnet run no
-- projeto. Arquivo solto: dotnet run arquivo.cs ("file-based app"),
-- que exige o .NET SDK 10 ou mais novo.
-- =========================================================
M.runner_filetypes = {
  cs = 'cd $dir && d="$PWD"; '
    .. 'while [ "$d" != "/" ] && ! ls "$d"/*.csproj >/dev/null 2>&1; do d="$(dirname "$d")"; done; '
    .. 'if [ "$d" != "/" ]; then dotnet run --project "$d"; else dotnet run $fileName; fi',
}

-- =========================================================
-- dotnet: atalhos sob o prefixo <leader>c (precisam de .sln, .slnx ou
-- .csproj na pasta do projeto ou acima dela)
-- =========================================================
local function rodar_dotnet(args)
  local raiz = raiz_dotnet()
  if not raiz then
    vim.notify("Nenhum .sln/.csproj encontrado: este atalho precisa de um projeto .NET", vim.log.levels.WARN)
    return
  end
  vim.cmd("botright new | resize 15")
  local cmd = { "dotnet" }
  vim.list_extend(cmd, args)
  vim.fn.jobstart(cmd, { term = true, cwd = raiz })
end

-- <leader>ct : roda todos os testes do projeto. O logger "console" com
-- verbosity=detailed mostra o que os testes escrevem com Console.WriteLine.
vim.keymap.set("n", "<leader>ct", function()
  rodar_dotnet({ "test", "--logger", "console;verbosity=detailed" })
end, { desc = "C#: testar projeto inteiro (dotnet test)" })

-- <leader>cf : roda APENAS o método de teste onde o cursor está (ou o
-- mais próximo acima). Procura "void nome(" ou "Task nome(" subindo a
-- partir do cursor e filtra pelo nome.
vim.keymap.set("n", "<leader>cf", function()
  local bufnr = vim.api.nvim_get_current_buf()
  local cursor_line = vim.api.nvim_win_get_cursor(0)[1]
  local nome = nil

  for lnum = cursor_line, 1, -1 do
    local linha = vim.api.nvim_buf_get_lines(bufnr, lnum - 1, lnum, false)[1] or ""
    nome = linha:match("void%s+([%w_]+)%s*%(") or linha:match("Task%s+([%w_]+)%s*%(")
    if nome then
      break
    end
  end

  if not nome then
    vim.notify("Nenhum método encontrado acima do cursor", vim.log.levels.WARN)
    return
  end

  rodar_dotnet({ "test", "--filter", "FullyQualifiedName~" .. nome, "--logger", "console;verbosity=detailed" })
end, { desc = "C#: testar apenas o método sob o cursor" })

-- <leader>cb : compila o projeto
vim.keymap.set("n", "<leader>cb", function()
  rodar_dotnet({ "build" })
end, { desc = "C#: compilar projeto (dotnet build)" })

-- =========================================================
-- Debug (netcoredbg): registra o adaptador e uma configuração de
-- launch pro filetype "cs". Em projeto .NET, compila (dotnet build) e
-- sugere bin/Debug/<framework>/<nome do projeto>.dll. O adaptador é
-- iniciado com --interpreter=vscode (modo DAP).
-- =========================================================
function M.setup_debug()
  local safe_require = require("martini.utils.safe_require")
  safe_require("dap", function(dap)
    local caminho = vim.fn.exepath("netcoredbg")
    if caminho == "" then
      vim.notify("netcoredbg não encontrado — debug de C# desativado (:MasonInstall netcoredbg)", vim.log.levels.WARN)
      return
    end

    dap.adapters.netcoredbg = {
      type = "executable",
      command = caminho,
      args = { "--interpreter=vscode" },
    }

    dap.configurations.cs = {
      {
        name = "Debug (netcoredbg)",
        type = "netcoredbg",
        request = "launch",
        program = function()
          local raiz = raiz_dotnet()
          local sugestao = vim.fn.getcwd() .. "/"
          if raiz then
            local resultado = vim.system({ "dotnet", "build" }, { cwd = raiz, text = true }):wait()
            if resultado.code ~= 0 then
              vim.notify("dotnet build falhou:\n" .. (resultado.stdout or ""), vim.log.levels.ERROR)
            end
            sugestao = raiz .. "/bin/Debug/"
            local projeto = vim.fn.glob(raiz .. "/*.csproj", false, true)[1]
            if projeto then
              local nome = vim.fn.fnamemodify(projeto, ":t:r")
              local dlls = vim.fn.glob(raiz .. "/bin/Debug/*/" .. nome .. ".dll", false, true)
              if #dlls > 0 then
                sugestao = dlls[#dlls]
              end
            end
          end
          return vim.fn.input("Caminho do .dll compilado: ", sugestao, "file")
        end,
        cwd = "${workspaceFolder}",
        stopAtEntry = false,
      },
    }
  end, "debug de C# (F5/breakpoints em arquivos .cs)")
end

return M
