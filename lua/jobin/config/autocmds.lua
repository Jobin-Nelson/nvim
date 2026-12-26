vim.api.nvim_create_autocmd('TextYankPost', {
  group = vim.api.nvim_create_augroup('jobin/TextYankPost', { clear = true }),
  callback = function()
    vim.hl.hl_op { higroup = 'Visual', timeout = 200 }
  end,
  pattern = '*',
})

vim.api.nvim_create_autocmd({ 'FileType' }, {
  group = vim.api.nvim_create_augroup('jobin/bigfile', { clear = true }),
  desc = 'Disable features in big files',
  pattern = 'bigfile',
  callback = function(ev)
    vim.api.nvim_buf_call(ev.buf, function()
      vim.schedule(function()
        vim.bo[ev.buf].syntax = vim.filetype.match({ buf = ev.buf }) or ''
        vim.wo[0][0].foldmethod = 'indent'
      end)
    end)
  end
})

-- vim.api.nvim_create_autocmd('ColorScheme', {
--   group = vim.api.nvim_create_augroup('jobin/Colorscheme', { clear = true }),
--   callback = function(_)
--     vim.api.nvim_set_hl(0, 'TreesitterContextBottom', {
--       underline = true,
--     })
--   end,
-- })

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('jobin/OverrideDefault', { clear = true }),
  pattern = '*',
  callback = function(_)
    vim.opt_local.formatoptions:remove('o')
  end
})

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('jobin/dir', { clear = true }),
  desc = 'Delete directory buffers',
  pattern = 'directory',
  callback = function(ev)
    vim.api.nvim_set_option_value('bufhidden', 'wipe', { buf = ev.buf })
  end
})
