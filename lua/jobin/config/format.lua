local formatters = {
  lua = 'stylua -',
  javascript = 'prettier --stdin-filepath %',
  typescript = 'prettier --stdin-filepath %',
  typescriptreact = 'prettier --stdin-filepath %',
  json = 'prettier --stdin-filepath %',
  markdown = 'prettier --stdin-filepath %',
  python = 'ruff format -',
}

vim.api.nvim_create_autocmd('BufWritePre', {
  group = vim.api.nvim_create_augroup('jobin/FormatOnSave', { clear = true }),
  desc = 'Auto Format on Save',
  callback = function(ev)
    local buf = ev.buf
    local ft = vim.bo[buf].filetype
    local cmd = formatters[ft]

    if cmd then
      local bufname = vim.api.nvim_buf_get_name(buf)
      local resolved = vim.split(cmd:gsub('%%', bufname), ' ', { plain = true })

      local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      local output = vim.system(resolved, { text = true, stdin = lines }):wait(1000)

      if output.code ~= 0 then return end

      local formatted = vim.split(output.stdout, '\n', { plain = true })

      if formatted[#formatted] == '' then
        table.remove(formatted)
      end

      vim.api.nvim_buf_set_lines(buf, 0, -1, false, formatted)
    else
      -- No external formatter: try lsp
      for _, cl in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
        if cl:supports_method("textDocument/formatting") then
          vim.lsp.buf.format({ bufnr = buf, id = cl.id, async = false })
          break
        end
      end
    end
  end
})
