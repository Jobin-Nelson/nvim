---@type vim.lsp.Config
return {
  cmd = { 'ruff', 'server' },
  filetypes = { 'python' },
  root_markers = { 'pyproject.toml', 'ruff.toml', '.git' },
  cmd_env = { RUFF_TRACE = 'messages' },
  init_options = {
    settings = {
      lint = {
        enable = false,
      },
      logLevel = "error",
    },
  },
  on_init = function(client)
    -- so that we can have format on save since ruff dynamic registers
    -- formatting capabilities
    client.server_capabilities.documentFormattingProvider = true
  end
}
