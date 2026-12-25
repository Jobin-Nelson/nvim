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

-- ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓
-- ┃                          Types                           ┃
-- ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛

---@class JFindOpts
---@field cmd string|string[]
---@field pattern string?
---@field title string?
---@field cwd string?

-- ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓
-- ┃                   Core Implementation                    ┃
-- ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛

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

  vim.keymap.set('n', '<leader><C-a>', function()
    local sel_file = vim.api.nvim_get_current_line()
    vim.cmd("$argadd " .. sel_file)
    vim.notify(sel_file .. ' added to args', vim.log.levels.INFO)
  end, { buf = opts.buf })
end

---@param opts JFindOpts
function M.find_files(opts)
  local pattern = opts.pattern
  local cmd = opts.cmd
  local cwd = (opts.cwd and opts.cwd ~= '') and vim.fn.fnamemodify(opts.cwd, ':p') or vim.fn.getcwd()

  if type(cmd) == 'string' then
    if pattern and pattern ~= '' then
      cmd = opts.cmd .. ' | grep -i ' .. vim.fn.shellescape(pattern)
    end
    cmd = { 'sh', '-c', cmd }
  end

  vim.system(cmd, { text = true, cwd = cwd }, function(res)
    if res.code ~= 0 and res.code ~= 1 then
      vim.schedule(function()
        vim.notify('Command failed: ' .. (res.stderr or ''), vim.log.levels.ERROR)
      end)
      return
    end

    local files = vim.split(res.stdout or '', '\n', { trimempty = true })
    vim.schedule(function()
      local jwin = require('jobin.config.custom.utils').create_floating_window({
        title = opts.title,
        width = 0.6,
        height = 0.5,
      })
      -- local jwin = require('jobin.config.custom.utils').create_bottom_window()

      local win_opts = {
        number = true,
        relativenumber = true,
      }
      for field, value in pairs(win_opts) do
        vim.api.nvim_set_option_value(field, value, { win = jwin.win })
      end

      vim.api.nvim_buf_set_lines(jwin.buf, 0, -1, false, files)

      require('jobin.config.find').win_keymaps(jwin)
    end)
  end)
end

return M
