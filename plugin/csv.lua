-- CSV: csvview.nvim
-- Shows CSV and TSV files as aligned, colored columns with a sticky header row.
-- The alignment is virtual text, so the file itself is never changed.
-- Turns on automatically for CSV/TSV files. Toggle with <leader>tc.

vim.pack.add({ 'https://github.com/hat0uma/csvview.nvim' })

require('csvview').setup({
  keymaps = {
    -- Text objects for a field: `cif` changes a value, `daf` deletes one.
    -- Only active in CSV view. <Tab> is left alone because it's also <C-i>.
    textobject_field_inner = { 'if', mode = { 'o', 'x' } },
    textobject_field_outer = { 'af', mode = { 'o', 'x' } },
  },
})

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Show CSV files as aligned columns',
  group = vim.api.nvim_create_augroup('csv-view', { clear = true }),
  pattern = { 'csv', 'tsv' },
  callback = function(args)
    if not require('csvview').is_enabled(args.buf) then
      require('csvview').enable(args.buf)
    end
  end,
})

vim.keymap.set('n', '<leader>tc', '<cmd>CsvViewToggle<CR>', { desc = '[T]oggle [C]SV columns' })

-- vim: ts=2 sts=2 sw=2 et
