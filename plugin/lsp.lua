-- LSP: language servers, mason, fidget
-- Provides go-to-definition, find references, autocompletion, symbol search, and more.
--
-- LSP stands for Language Server Protocol. It's a protocol that helps editors
-- and language tooling communicate in a standardized fashion.
--
-- In general, you have a "server" which is some tool built to understand a particular
-- language (such as `gopls`, `lua_ls`, `rust_analyzer`, etc.). These Language Servers
-- are standalone processes that communicate with some "client" - in this case, Neovim!
--
-- Thus, Language Servers are external tools that must be installed separately from
-- Neovim. This is where `mason` and related plugins come into play.
--
-- If you're wondering about lsp vs treesitter, you can check out the wonderfully
-- and elegantly composed help section, `:help lsp-vs-treesitter`

vim.pack.add({
  -- fidget: useful status updates for LSP (shows progress in bottom right)
  'https://github.com/j-hui/fidget.nvim',

  -- mason: automatically install LSPs and related tools to stdpath
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/mason-org/mason-lspconfig.nvim',
  'https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim',

  -- lspconfig: quickstart configs for the Neovim LSP client
  'https://github.com/neovim/nvim-lspconfig',
})

require('fidget').setup({})
require('mason').setup({})

--  This function gets run when an LSP attaches to a particular buffer.
--    That is to say, every time a new file is opened that is associated with
--    an lsp (for example, opening `main.rs` is associated with `rust_analyzer`) this
--    function will be executed to configure the current buffer
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
  callback = function(event)
    -- NOTE: Remember that Lua is a real programming language, and as such it is possible
    -- to define small helper and utility functions so you don't have to repeat yourself.
    --
    -- In this case, we create a function that lets us more easily define mappings specific
    -- for LSP related items. It sets the mode, buffer and description for us each time.
    local map = function(keys, func, desc, mode)
      mode = mode or 'n'
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
    end

    -- Jump to the definition of the word under your cursor.
    --  This is where a variable was first declared, or where a function is defined, etc.
    --  To jump back, press <C-o>.
    map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')

    -- WARN: This is not Goto Definition, this is Goto Declaration.
    --  For example, in C this would take you to the header.
    map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

    -- Find references for the word under your cursor.
    --  nowait: Neovim has built-in grn, gra, grr, etc. Without it, gr pauses for 'timeoutlen'.
    vim.keymap.set('n', 'gr', require('telescope.builtin').lsp_references, { buffer = event.buf, nowait = true, desc = 'LSP: [G]oto [R]eferences' })

    -- Jump to the implementation of the word under your cursor.
    --  Useful when your language has ways of declaring types without an actual implementation.
    map('gI', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')

    -- Jump to the type of the word under your cursor.
    --  Useful when you're not sure what type a variable is and you want to see
    --  the definition of its *type*, not where it was *defined*.
    map('gy', require('telescope.builtin').lsp_type_definitions, '[G]oto [T]ype Definition')

    -- Rename the variable under your cursor.
    --  Most Language Servers support renaming across files, etc.
    map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')

    -- Execute a code action, usually your cursor needs to be on top of an error
    --  or a suggestion from your LSP for this to activate.
    map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })

    -- The following two autocommands are used to highlight references of the
    -- word under your cursor when your cursor rests there for a little while.
    --    See `:help CursorHold` for information about when this is executed
    --
    -- When you move your cursor, the highlights will be cleared (the second autocommand).
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
      local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })

      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })

      vim.api.nvim_create_autocmd('LspDetach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
        callback = function(event2)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds({ group = 'kickstart-lsp-highlight', buffer = event2.buf })
        end,
      })
    end

    -- The following code creates a keymap to toggle inlay hints in your
    -- code, if the language server you are using supports them
    --
    -- This may be unwanted, since they displace some of your code
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
      map('<leader>th', function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }))
      end, '[T]oggle Inlay [H]ints')
    end
  end,
})

-- Diagnostic Config
-- See :help vim.diagnostic.Opts
vim.diagnostic.config({
  severity_sort = true,
  float = { border = 'rounded', source = 'if_many' },
  underline = { severity = vim.diagnostic.severity.ERROR },
  signs = vim.g.have_nerd_font and {
    text = {
      [vim.diagnostic.severity.ERROR] = '󰅚 ',
      [vim.diagnostic.severity.WARN] = '󰀪 ',
      [vim.diagnostic.severity.INFO] = '󰋽 ',
      [vim.diagnostic.severity.HINT] = '󰌶 ',
    },
  } or {},
  virtual_text = {
    source = 'if_many',
    spacing = 2,
    format = function(diagnostic)
      local diagnostic_message = {
        [vim.diagnostic.severity.ERROR] = diagnostic.message,
        [vim.diagnostic.severity.WARN] = diagnostic.message,
        [vim.diagnostic.severity.INFO] = diagnostic.message,
        [vim.diagnostic.severity.HINT] = diagnostic.message,
      }
      return diagnostic_message[diagnostic.severity]
    end,
  },
})

-- Enable the following language servers
--  Feel free to add/remove any LSPs that you want here. They will automatically be installed.
--
--  Add any additional override configuration in the following tables. Available keys are:
--  - cmd (table): Override the default command used to start the server
--  - filetypes (table): Override the default list of associated filetypes for the server
--  - capabilities (table): Override fields in capabilities. Can be used to disable certain LSP features.
--  - settings (table): Override the default settings passed when initializing the server.
--        For example, to see the options for `lua_ls`, you could go to: https://luals.github.io/wiki/settings/
local servers = {
  -- See `:help lspconfig-all` for a list of all the pre-configured LSPs
  bashls = {}, -- Shell
  clangd = {}, -- C and C++
  gopls = {}, -- Go
  jdtls = {}, -- Java
  metals = {}, -- Scala (not in Mason: install with `cs install metals`)
  pyright = {}, -- Python
  ruby_lsp = {}, -- Ruby
  rust_analyzer = {}, -- Rust
  ts_ls = {}, -- JavaScript and TypeScript

  -- Config files
  dockerls = {}, -- Dockerfile
  jsonls = {}, -- JSON
  taplo = {}, -- TOML
  yamlls = {}, -- YAML

  lua_ls = {
    -- cmd = { ... },
    -- filetypes = { ... },
    -- capabilities = {},
    settings = {
      Lua = {
        completion = {
          callSnippet = 'Replace',
        },
        -- You can toggle below to ignore Lua_LS's noisy `missing-fields` warnings
        -- diagnostics = { disable = { 'missing-fields' } },
      },
    },
  },
}

-- Some servers need a program that Mason can't provide. Skip them on machines that
-- don't have it, so there are no install or startup errors. Once the program is
-- installed, restarting Neovim picks the server up.
local requires = {
  bashls = 'npm',
  dockerls = 'npm',
  gopls = 'go',
  jdtls = 'java',
  jsonls = 'npm',
  metals = 'metals',
  pyright = 'npm',
  ruby_lsp = 'gem',
  ts_ls = 'npm',
  yamlls = 'npm',
}
for name, program in pairs(requires) do
  if vim.fn.executable(program) == 0 then
    servers[name] = nil
  end
end

-- Ensure the servers and tools above are installed
--
-- To check the current status of installed tools and/or manually install
-- other tools, you can run
--    :Mason
--
-- You can press `g?` for help in this menu.
--
-- You can add other tools here that you want Mason to install
-- for you, so that they are available from within Neovim.
local ensure_installed = vim.tbl_filter(function(name)
  return name ~= 'metals' -- Not in Mason's registry
end, vim.tbl_keys(servers))
vim.list_extend(ensure_installed, {
  'stylua', -- Used to format Lua code
  'shellcheck', -- Used by bashls for shell diagnostics

  -- Formatters used by conform (see plugin/formatting.lua). rustfmt and gofmt come
  -- with their toolchains. C, C++, Java and Scala are formatted by their servers.
  'black',
  'isort',
  'prettier',
  'shfmt',
  { 'goimports', condition = function() return vim.fn.executable('go') == 1 end },
  { 'rubocop', condition = function() return vim.fn.executable('gem') == 1 end },
})
require('mason-tool-installer').setup({ ensure_installed = ensure_installed })

-- Register our overrides before anything enables a server. These merge on top of
-- the defaults from nvim-lspconfig. blink.cmp adds its completion capabilities to
-- every server by itself, so they don't need to be passed here.
-- See `:help vim.lsp.config()`
for name, server in pairs(servers) do
  vim.lsp.config(name, server)
  vim.lsp.enable(name)
end

-- Translates server names to mason package names (lua_ls -> lua-language-server) and
-- enables any other servers installed by hand through :Mason.
require('mason-lspconfig').setup({ automatic_enable = true })

-- vim: ts=2 sts=2 sw=2 et
