-- Python (pyright) and TypeScript are set up by the LazyVim language extras in
-- lua/config/lazy.lua. This file only overrides what differs from those defaults.

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- Use the system clangd (from the clang package) instead of Mason's copy
        clangd = {
          mason = false,
        },
      },
    },
  },
}
