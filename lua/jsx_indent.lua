-- Indentation for JSX and TSX, used as 'indentexpr' (set in plugin/treesitter.lua).
--
-- Treesitter indents valid code well, but half-typed JSX (an unclosed tag or paren)
-- doesn't parse, and new lines fall back to column 0. While the file has a syntax
-- error, indent relative to the previous line instead.

local M = {}

---@param line string trimmed text of the previous line
local function opens_block(line)
  if line:find('[%(%[{]$') or line:find('=>$') then
    return true
  end
  if line:find('/>$') or line:find('</[%w%.:_-]*>$') then
    return false
  end
  -- `<div>`, or the lone `>` that ends a multi-line opening tag
  if line:find('>$') then
    return true
  end
  -- `<Foo` with its attributes still to come
  return line:find('^<%a') ~= nil and not line:find('</', 1, true)
end

---@param line string trimmed text of the current line
local function closes_block(line)
  return line:find('^[%)%]}>]') ~= nil or line:find('^</') ~= nil or line:find('^/>') ~= nil
end

local function from_previous_line(lnum)
  local prev = vim.fn.prevnonblank(lnum - 1)
  if prev == 0 then
    return 0
  end
  local indent = vim.fn.indent(prev)
  if opens_block(vim.trim(vim.fn.getline(prev))) then
    indent = indent + vim.fn.shiftwidth()
  end
  if closes_block(vim.trim(vim.fn.getline(lnum))) then
    indent = indent - vim.fn.shiftwidth()
  end
  return math.max(indent, 0)
end

function M.expr()
  local tree = vim.treesitter.get_parser(0):parse()[1]
  if tree:root():has_error() then
    return from_previous_line(vim.v.lnum)
  end
  return require('nvim-treesitter').indentexpr()
end

return M

-- vim: ts=2 sts=2 sw=2 et
