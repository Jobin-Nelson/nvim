-- vim.api.nvim_create_autocmd("CmdlineChanged", {
--   group = vim.api.nvim_create_augroup('jobin/CmdLineChanged', { clear = true }),
--   pattern = ":",
--   callback = function()
--     vim.fn.wildtrigger()
--   end
-- })

-- function _G.my_find(text, _)
--   local files = vim.fn.glob("**/*", false, true)
--   return vim.fn.matchfuzzy(files, text)
-- end

-- vim.opt.findfunc = "v:lua.my_find"

local M = {}

---@param opts JWin
function M.win_keymaps(opts)
  local keymaps = {
    ['<Enter>'] = 'edit ',
    ['<C-s>'] = 'vsp ',
    ['<C-x>'] = 'sp ',
    ['<C-t>'] = 'tabedit ',
  }
  for map, com in pairs(keymaps) do
    vim.keymap.set('n', map, function()
      local sel_file = vim.api.nvim_get_current_line()
      vim.api.nvim_win_close(opts.win, true)
      vim.cmd(com .. vim.fn.fnameescape(sel_file))
    end, { buf = opts.buf })
  end

  vim.keymap.set('n', '<leader><C-f>', function()
    require('jobin.config.custom.utils').toggle_floating(opts, ' Find Files ')
  end, { buf = opts.buf })
end

return M
