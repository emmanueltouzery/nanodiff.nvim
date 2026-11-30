local async = vim.async
local options = require('core.options')
local git_adapter = require('git.git')
local tabdata = require('core.tabdata')

local M = {
  lib = {
    filetree = require('core.filetree'),
    tabdata = require('core.tabdata'),
    io_helpers = require('core.io_helpers'),
  },
}

local function init()
  local function set_alt_bg()
    if next(vim.api.nvim_get_hl(0, { name = "AltLineBg" })) then
      return -- already defined, leave it alone
    end
    local bg = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg or 0
    local d = vim.o.background == "dark" and 20 or -20
    local function ch(shift)
      local c = math.floor(bg / shift) % 256
      return math.max(0, math.min(255, c + d)) * shift
    end
    vim.api.nvim_set_hl(0, "AltLineBg", { bg = ch(65536) + ch(256) + ch(1) })
  end

  set_alt_bg()
  vim.api.nvim_create_autocmd("ColorScheme", { callback = set_alt_bg })
end

local function with_vsc(opts, cb)
  async.run(function()
    local tasks = vim.tbl_map(function(a)
      return async.run(function()
        return a, a.get_repo_root()
      end):detach()
    end, opts.vcs_adapters or {git_adapter})

    local best_adapter = nil
    local shortest_path = nil
    for task in async.iter(tasks) do
      local ok, a, path = async.pawait(task)
      if ok then
        if shortest_path == nil or #path < #shortest_path then
          best_adapter = a
          shortest_path = path
        end
      end
    end

    if best_adapter then
      cb(best_adapter, opts)
    else
      vim.notify("No source control repository found!", vim.log.levels.WARN, {source="nanodiff"})
    end
  end):raise_on_error()
end

function M.status(opts)
  opts = options.apply_option_defaults(opts, options.get_status_options())
  init()
  tabdata.init()
  with_vsc(opts, function(adapter, opts)
    adapter.status(opts)
  end)
end

function M.revspec(revspec, opts)
  opts = options.apply_option_defaults(opts, options.get_revspec_options())
  init()
  tabdata.init()
  with_vsc(opts, function(adapter, opts)
    adapter.revspec(revspec, opts)
  end)
end

function M.log(opts)
  opts = options.apply_option_defaults(opts, options.get_log_options())
  init()
  tabdata.init()
  with_vsc(opts, function(adapter, opts)
    adapter.log(opts)
  end)
end

function M.stashes(opts)
  opts = options.apply_option_defaults(opts, options.get_stashes_options())
  init()
  tabdata.init()
  with_vsc(opts, function(adapter, opts)
    adapter.stashes(opts)
  end)
end

function M.get_adapter(cb, opts)
  with_vsc(opts or {}, cb)
end

return M
