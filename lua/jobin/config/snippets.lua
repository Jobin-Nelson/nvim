local M = {}

local snippet_dir = vim.fn.stdpath("config") .. "/snippets"
local cache = {} -- filetype -> list of { prefix, body, description }
local manifest = nil

-- Map VS Code language IDs to Neovim filetypes where they differ
local lang_map = {
  shellscript = "sh",
  shell = "sh",
}

local function read_json(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return nil
  end
  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  return decoded_ok and data or nil
end

local function load_manifest()
  if manifest then
    return manifest
  end
  manifest = {} -- ft -> { paths... }
  local pkg = read_json(snippet_dir .. "/package.json")
  if not (pkg and pkg.contributes and pkg.contributes.snippets) then
    return manifest
  end

  for _, entry in ipairs(pkg.contributes.snippets) do
    local langs = type(entry.language) == "table" and entry.language or { entry.language }
    local full_path = vim.fs.normalize(snippet_dir .. "/" .. entry.path)
    for _, lang in ipairs(langs) do
      local ft = lang_map[lang] or lang
      manifest[ft] = manifest[ft] or {}
      table.insert(manifest[ft], full_path)
    end
  end
  return manifest
end

function M.get_snippets(ft)
  if cache[ft] then
    return cache[ft]
  end

  local reg = load_manifest()
  local paths = {}
  -- vim.list_extend(paths, reg["all"] or {})
  vim.list_extend(paths, reg[ft] or {})

  local list = {}
  for _, path in ipairs(paths) do
    local raw = read_json(path)
    if raw then
      for name, item in pairs(raw) do
        local prefixes = type(item.prefix) == "table" and item.prefix or { item.prefix }
        local body = type(item.body) == "table" and table.concat(item.body, "\n") or item.body
        for _, prefix in ipairs(prefixes) do
          table.insert(list, {
            name = name,
            prefix = prefix,
            body = body,
            description = item.description or name,
          })
        end
      end
    end
  end

  cache[ft] = list
  return list
end

-- Expand snippet matching the word immediately before the cursor
function M.expand_at_cursor()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2]
  local before = line:sub(1, col)
  local word = before:match("[%w_%-]+$")
  if not word then
    return false
  end

  for _, snip in ipairs(M.get_snippets(vim.bo.filetype)) do
    if snip.prefix == word then
      vim.schedule(function()
        -- Remove the typed prefix before expanding
        vim.api.nvim_buf_set_text(0, vim.fn.line(".") - 1, col - #word, vim.fn.line(".") - 1, col, { "" })
        vim.snippet.expand(snip.body)
      end)
      return true
    end
  end
  return false
end

-- Built-in omnifunc / completion-menu compatible helper (<C-x><C-u>)
function M.completefunc(findstart, base)
  if findstart == 1 then
    local line = vim.api.nvim_get_current_line()
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local start = line:sub(1, col):find("[%w_%-]+$")
    return start and (start - 1) or -3
  end

  local matches = {}
  local escaped = vim.pesc(base)
  for _, snip in ipairs(M.get_snippets(vim.bo.filetype)) do
    if snip.prefix:find("^" .. escaped) then
      table.insert(matches, {
        word = snip.prefix,
        abbr = snip.prefix,
        menu = "[Snip] " .. snip.description,
        user_data = { snippet_body = snip.body },
      })
    end
  end

  -- Automatically expand immediately if there is exactly one match
  if #matches == 1 then
    local only = matches[1]
    vim.schedule(function()
      local cur = vim.api.nvim_win_get_cursor(0)
      local row, col = cur[1], cur[2]
      vim.api.nvim_buf_set_text(0, row - 1, col - #base, row - 1, col, { "" })
      vim.snippet.expand(only.user_data.snippet_body)
    end)
    return {}
  end

  return matches
end

-- Browse and insert any snippet for the current buffer via vim.ui.select
function M.select()
  local snips = M.get_snippets(vim.bo.filetype)
  if vim.tbl_isempty(snips) then
    vim.notify("No snippets for filetype: " .. vim.bo.filetype, vim.log.levels.INFO)
    return
  end

  vim.ui.select(snips, {
    prompt = "Insert Snippet:",
    format_item = function(item)
      return string.format("%-16s │ %s", item.prefix, item.description)
    end,
  }, function(choice)
    if choice then
      vim.api.nvim_feedkeys("a", "n", false)
      vim.schedule(function()
        vim.snippet.expand(choice.body)
      end)
    end
  end)
end

function M.setup()
  -- 1. Expand prefix at cursor or jump to next tabstop with <Tab>
  vim.keymap.set({ "i", "s" }, "<Tab>", function()
    if vim.snippet.active({ direction = 1 }) then
      return "<Cmd>lua vim.snippet.jump(1)<CR>"
    end
    if vim.fn.mode() == "i" and M.expand_at_cursor() then
      return ""
    end
    return "<Tab>"
  end, { expr = true, silent = true, desc = "Expand snippet or jump forward" })

  vim.keymap.set({ "i", "s" }, "<S-Tab>", function()
    if vim.snippet.active({ direction = -1 }) then
      return "<Cmd>lua vim.snippet.jump(-1)<CR>"
    end
    return "<S-Tab>"
  end, { expr = true, silent = true, desc = "Jump backward in snippet" })

  -- 2. Optional: Trigger snippet completion menu with <C-x><C-u> and expand on accept
  -- vim.opt.completefunc = "v:lua.require('jobin.config.snippets').completefunc"
  -- vim.opt.completefunc = M.completefunc
  -- vim.api.nvim_create_autocmd("CompleteDone", {
  --   group = vim.api.nvim_create_augroup('jobin/SnippetCompletion', { clear = true }),
  --   callback = function()
  --     local item = vim.v.completed_item
  --     local body = item and item.user_data and item.user_data.snippet_body
  --     if body then
  --       -- local line = vim.api.nvim_get_current_line()
  --       local cur = vim.api.nvim_win_get_cursor(0)
  --       vim.api.nvim_buf_set_text(0, cur[1] - 1, cur[2] - #item.word, cur[1] - 1, cur[2], { "" })
  --       vim.snippet.expand(body)
  --     end
  --   end,
  -- })

  -- 3. Optional: Fuzzy-search snippets using native vim.ui.select
  vim.keymap.set({ "n", "i" }, "<leader><C-s>", M.select, { desc = "Select and insert snippet" })
end

return M
