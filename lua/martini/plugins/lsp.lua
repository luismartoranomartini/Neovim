-- =========================================================
-- lua/martini/plugins/lsp.lua
-- Servidores LSP (Neovim 0.12 API nativa — sem nvim-lspconfig) e
-- keymaps ativados em LspAttach.
-- completion.lua carrega ANTES deste arquivo e define
-- vim.lsp.config["*"].capabilities — os servidores abaixo herdam isso.
--
-- ESCOPO REDUZIDO (set/2026): gopls (Go), ts_ls (JS/TS), html/cssls
-- (web + templates Go), clangd (C), pyright (Python, 19/10/2026).
--
-- CORREÇÃO (07/09/2026): [d/]d usavam vim.diagnostic.goto_prev/
-- goto_next diretamente. Ambos deprecados desde o Neovim 0.11 (ver
-- :help deprecated) em favor de vim.diagnostic.jump({count=...}) —
-- continuam funcionando, mas emitem aviso de depreciação na PRIMEIRA
-- vez que forem chamados na sessão (por isso não aparecia no
-- :checkhealth: a checagem de depreciação só flagra o que já foi
-- efetivamente executado, não o que está só mapeado). Trocado pela
-- API atual, com float=true pra manter o comportamento de abrir a
-- janela flutuante com a mensagem do diagnóstico (era o padrão
-- implícito de goto_prev/goto_next; o jump() novo não abre por
-- padrão, então precisa ser pedido explicitamente).
--
-- TABOUT vs <Tab> NATIVO DE SNIPPET (26/09/2026): descoberto ao
-- depurar por que tabout.nvim (plugins/tabout.lua) não pulava fora de
-- aspas/parênteses em NENHUM arquivo com LSP conectado (Go, TS, C):
-- o Neovim 0.11+ registra, neste MESMO evento LspAttach, um <Tab>
-- NATIVO e LOCAL AO BUFFER (vim.snippet.jump, ver vim._defaults do
-- próprio runtime). Mapeamento local ao buffer SEMPRE vence o global
-- do tabout, não importa em que ordem os plugins carregam — por isso
-- só funcionava depois de chamar require("tabout").setup() nA MÃO,
-- depois do LSP já ter conectado. Corrigido sobrescrevendo <Tab> pro
-- <Plug>(Tabout) aqui dentro, DEPOIS do autocmd nativo (autocmds do
-- mesmo evento rodam na ordem em que foram registrados — o nosso,
-- definido durante o carregamento dos plugins, roda depois do
-- embutido no runtime). EXCLUI os filetypes de Emmet: completion.lua
-- já define um <Tab> local ao buffer pra eles (cmp → Emmet) e
-- QUEREMOS que esse vença ali, não o tabout — html/cssls também
-- passam por este LspAttach, então a checagem de filetype é
-- necessária pra não quebrar o Emmet.
-- =========================================================

-- ── Keymaps LSP (ativados ao conectar) ───────────────────
-- gd/K/[d/]d DELIBERADAMENTE mantidos sem prefixo <leader> — convenção
-- universal do ecossistema Neovim (ver :h lsp-quickstart).
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local opts = { buffer = args.buf, silent = true }
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
    vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
    vim.keymap.set("n", "[d", function()
      vim.diagnostic.jump({ count = -1, float = true })
    end, opts)
    vim.keymap.set("n", "]d", function()
      vim.diagnostic.jump({ count = 1, float = true })
    end, opts)
    vim.keymap.set("n", "<leader>fr", vim.lsp.buf.rename, opts)
    vim.keymap.set("n", "<leader>fu", vim.lsp.buf.references, opts)

    -- Ver nota "TABOUT vs <Tab> NATIVO DE SNIPPET" no topo do arquivo.
    local emmet_filetypes = { html = true, css = true, scss = true, javascriptreact = true, typescriptreact = true }
    if not emmet_filetypes[vim.bo[args.buf].filetype] then
      vim.keymap.set("i", "<Tab>", "<Plug>(Tabout)", opts)
    end
  end,
})

-- ── Indicador de progresso (02/11/2026) ──────────────────
-- Mostra o andamento do servidor (ex.: "gopls 45% Loading workspace")
-- na parte de baixo da tela. Usa o evento LspProgress e o modo
-- "progress" do nvim_echo() (Neovim 0.12). Cada servidor tem um id
-- próprio, então a mesma mensagem é atualizada no lugar em vez de
-- empilhar linhas. Ao terminar, o status vira "success" e some.
vim.api.nvim_create_autocmd("LspProgress", {
  callback = function(ev)
    local params = ev.data and ev.data.params
    local value = params and params.value
    if not value then
      return
    end

    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    local nome = client and client.name or "LSP"
    local texto = value.message or value.title or ""

    pcall(vim.api.nvim_echo, { { texto } }, false, {
      id = "lsp-progress-" .. ev.data.client_id,
      kind = "progress",
      title = nome,
      status = value.kind == "end" and "success" or "running",
      percent = value.percentage,
    })
  end,
})

-- ── Servidores LSP ───────────────────────────────────────
local function configurar_lsp(nome, executavel, filetypes, root_markers)
  local caminho = vim.fn.exepath(executavel)
  if caminho == "" then
    vim.notify("LSP não encontrado: " .. executavel, vim.log.levels.WARN)
    return
  end
  vim.lsp.config[nome] = {
    cmd = { caminho, "--stdio" },
    filetypes = filetypes,
    root_markers = root_markers,
  }
  vim.lsp.enable(nome)
end

-- gopls não aceita --stdio; usa stdio por padrão sem flags
do
  local caminho = vim.fn.exepath("gopls")
  if caminho ~= "" then
    vim.lsp.config["gopls"] = {
      cmd = { caminho },
      filetypes = { "go", "gomod", "gowork" },
      root_markers = { "go.mod", "go.work", ".git" },
      settings = {
        gopls = {
          analyses = { unusedparams = true },
          staticcheck = true,
          semanticTokens = true,
          -- (08/10/2026) Orçamento de tempo por sugestão (padrão 100ms).
          -- Em unidade externa/lenta (/run/media), o gopls estourava o
          -- orçamento e cortava sugestões (ex.: pacotes sem import).
          completionBudget = "500ms",
        },
      },
    }
    vim.lsp.enable("gopls")
  else
    vim.notify("LSP não encontrado: gopls", vim.log.levels.WARN)
  end
end

configurar_lsp(
  "ts_ls",
  "typescript-language-server",
  { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  { "package.json", "tsconfig.json", ".git" }
)

configurar_lsp("html", "vscode-html-language-server", { "html", "gotmpl" }, { ".git" })

configurar_lsp("cssls", "vscode-css-language-server", { "css", "scss", "less" }, { ".git" })

-- pyright (19/10/2026): LSP de Python. pyright-langserver usa --stdio.
configurar_lsp(
  "pyright",
  "pyright-langserver",
  { "python" },
  { "pyproject.toml", "setup.py", "requirements.txt", ".git" }
)

-- rust-analyzer (07/11/2026): LSP de Rust. O pacote rustup do Arch não cria o
-- atalho rust-analyzer no PATH, então roda via "rustup run stable". Clippy no
-- lugar do cargo check padrão (diagnósticos mais completos ao salvar).
if vim.fn.executable("rustup") == 1 then
  vim.lsp.config["rust_analyzer"] = {
    cmd = { "rustup", "run", "stable", "rust-analyzer" },
    filetypes = { "rust" },
    root_dir = function(bufnr, on_dir)
      on_dir(
        vim.fs.root(bufnr, { "Cargo.toml", "rust-project.json", ".git" })
          or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
      )
    end,
    settings = {
      ["rust-analyzer"] = { check = { command = "clippy" } },
    },
  }
  vim.lsp.enable("rust_analyzer")
else
  vim.notify("rustup não encontrado: sudo pacman -S rustup", vim.log.levels.WARN)
end

-- jdtls (04/11/2026): LSP de Java (instalado pelo Mason). Usa uma pasta
-- de dados por projeto em ~/.cache/nvim/jdtls. Em arquivo solto, sem
-- pom.xml/build.gradle, a raiz vira a própria pasta do arquivo.
do
  local caminho = vim.fn.exepath("jdtls")
  if caminho ~= "" then
    local marcadores = { "pom.xml", "build.gradle", "build.gradle.kts", "settings.gradle", ".git" }
    -- (29/11/2026) java-debug-adapter (Mason) entra no jdtls como bundle;
    -- sem o jar a lista fica vazia e só o debug de Java some.
    local bundles = vim.fn.glob(
      vim.fn.stdpath("data") .. "/mason/packages/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
      true,
      true
    )
    vim.lsp.config["jdtls"] = {
      cmd = function(dispatchers, config)
        local raiz = config.root_dir or vim.fn.getcwd()
        local dados = vim.fn.stdpath("cache") .. "/jdtls/" .. vim.fn.sha256(raiz):sub(1, 12)
        return vim.lsp.rpc.start({ caminho, "-data", dados }, dispatchers, { env = { JAVA_HOME = "/usr/lib/jvm/java-25-openjdk" } })
      end,
      filetypes = { "java" },
      init_options = { bundles = bundles },
      root_dir = function(bufnr, on_dir)
        on_dir(vim.fs.root(bufnr, marcadores) or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
      end,
    }
    vim.lsp.enable("jdtls")
  else
    vim.notify("LSP não encontrado: jdtls (:MasonInstall jdtls)", vim.log.levels.WARN)
  end
end

-- htmx-lsp (09/09/2026): autocomplete de atributos hx-* em HTML e
-- templates Go. ATENÇÃO — diferente dos outros LSPs acima, esse é
-- melhor esforço, não confirmado: o próprio projeto
-- (rajasegar/htmx-lsp) marca só o Helix como testado, Neovim fica
-- desmarcado no checklist do README, e não existe exemplo oficial de
-- config pra nenhum dos dois. O --stdio é inferido pela convenção da
-- lib que ele usa por baixo (vscode-languageserver — mesma base do
-- html/cssls acima), não confirmado no README do htmx-lsp em si. Se
-- não conectar, `:LspLog` é o primeiro lugar pra olhar.
configurar_lsp("htmx", "htmx-lsp", { "html", "gotmpl" }, { ".git" })

-- clangd: LSP de C/C++. Não usa --stdio (já é o padrão).
do
  local caminho = vim.fn.exepath("clangd")
  if caminho ~= "" then
    vim.lsp.config["clangd"] = {
      cmd = { caminho },
      filetypes = { "c", "cpp", "objc", "objcpp" },
      root_markers = { "compile_commands.json", "compile_flags.txt", ".git", "Makefile" },
    }
    vim.lsp.enable("clangd")
  else
    vim.notify("LSP não encontrado: clangd", vim.log.levels.WARN)
  end
end

-- csharp-ls (29/11/2026): LSP de C#. Instalar: dotnet tool install --global
-- csharp-ls (fica em ~/.dotnet/tools, que precisa estar no PATH). Ele procura o
-- .sln/.slnx/.csproj a partir do diretório em que é iniciado, por isso o cwd é
-- a raiz do projeto. Sem .sln/.csproj (arquivo solto) o servidor não inicia.
do
  local caminho = vim.fn.exepath("csharp-ls")
  if caminho ~= "" then
    vim.lsp.config["csharp_ls"] = {
      cmd = function(dispatchers, config)
        return vim.lsp.rpc.start({ caminho }, dispatchers, { cwd = config.cmd_cwd or config.root_dir })
      end,
      filetypes = { "cs" },
      root_dir = function(bufnr, on_dir)
        local raiz = vim.fs.root(bufnr, function(nome)
          return nome:match("%.slnx?$") ~= nil or nome:match("%.csproj$") ~= nil
        end)
        if raiz then
          on_dir(raiz)
        end
      end,
      init_options = { AutomaticWorkspaceInit = true },
    }
    vim.lsp.enable("csharp_ls")
  else
    vim.notify("LSP não encontrado: csharp-ls (dotnet tool install --global csharp-ls)", vim.log.levels.WARN)
  end
end

-- lua_ls (01/10/2026): LSP de Lua pra editar esta própria config.
-- Sem ele, treesitter destacava .lua mas não havia completion/hover/
-- diagnóstico. Não usa --stdio. Avisa que `vim` é global e aponta o
-- runtime do Neovim como biblioteca, senão cada `vim.*` vira warning
-- de "undefined global". Instalar: pacman -S lua-language-server.
do
  local caminho = vim.fn.exepath("lua-language-server")
  if caminho ~= "" then
    vim.lsp.config["lua_ls"] = {
      cmd = { caminho },
      filetypes = { "lua" },
      root_markers = { ".luarc.json", ".luarc.jsonc", "init.lua", ".git" },
      settings = {
        Lua = {
          runtime = { version = "LuaJIT" },
          diagnostics = { globals = { "vim" } },
          workspace = {
            checkThirdParty = false,
            library = { vim.env.VIMRUNTIME },
          },
          telemetry = { enable = false },
        },
      },
    }
    vim.lsp.enable("lua_ls")
  else
    vim.notify("LSP não encontrado: lua-language-server", vim.log.levels.WARN)
  end
end
