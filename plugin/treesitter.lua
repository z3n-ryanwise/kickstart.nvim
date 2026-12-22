-- Treesitter: syntax highlighting, indentation, and code parsing
-- Treesitter provides much better syntax highlighting than regex-based approaches.
-- It builds a parse tree of your code, enabling accurate highlighting and text objects.
--
-- nvim-treesitter only installs parsers and queries. Highlighting and indentation
-- are Neovim features that we turn on per buffer in the FileType autocommand below.
-- Adapted from upstream kickstart.nvim. Needs the `tree-sitter` CLI and a C compiler.
--
-- The build step (:TSUpdate) is handled by the PackChanged hook in init.lua.
-- See `:help nvim-treesitter` and `:help treesitter-highlight`

vim.pack.add({
  'https://github.com/nvim-treesitter/nvim-treesitter',
})

local treesitter = require('nvim-treesitter')

-- Always installed. Other languages are installed the first time you open a file.
treesitter.install({ 'bash', 'c', 'diff', 'html', 'lua', 'luadoc', 'markdown', 'markdown_inline', 'query', 'vim', 'vimdoc' })

-- Ruby depends on vim's regex highlighting for its indent rules, so it keeps
-- regex syntax alongside treesitter and doesn't use treesitter indentation.
-- If another language indents weirdly, try adding it here.
local regex_indent = { ruby = true }

-- These use lua/jsx_indent.lua, which copes with half-typed code
local jsx_indent = { javascript = true, tsx = true }

---@param buf integer
---@param language string
local function try_attach(buf, language)
  -- The buffer may have been closed while its parser was installing
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  if not vim.treesitter.language.add(language) then
    return
  end

  vim.treesitter.start(buf, language)

  if regex_indent[language] then
    vim.bo[buf].syntax = 'ON'
  elseif jsx_indent[language] then
    vim.bo[buf].indentexpr = "v:lua.require'jsx_indent'.expr()"
    -- Also reindent on `>`, so closing tags line up as you finish typing them
    vim.bo[buf].indentkeys = vim.bo[buf].indentkeys .. ',<>>'
  elseif vim.treesitter.query.get(language, 'indents') then
    vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end
end

local available = treesitter.get_available()

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Enable treesitter, installing the parser if needed',
  group = vim.api.nvim_create_augroup('treesitter-attach', { clear = true }),
  callback = function(args)
    local language = vim.treesitter.language.get_lang(args.match)
    if not language then
      return
    end

    local installed = vim.tbl_contains(treesitter.get_installed('parsers'), language)
    if not installed and vim.tbl_contains(available, language) then
      treesitter.install(language):await(function()
        try_attach(args.buf, language)
      end)
    else
      -- Also covers parsers that don't come from nvim-treesitter
      try_attach(args.buf, language)
    end
  end,
})

-- vim: ts=2 sts=2 sw=2 et
