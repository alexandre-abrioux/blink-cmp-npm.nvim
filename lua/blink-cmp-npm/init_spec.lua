local source = require("blink-cmp-npm")

describe("npm completion failures", function()
  local original_system, original_get_text, original_get_node, original_types

  before_each(function()
    original_system = vim.system
    original_get_text = vim.api.nvim_buf_get_text
    original_get_node = vim.treesitter.get_node
    original_types = package.loaded["blink.cmp.types"]
    package.loaded["blink.cmp.types"] = { CompletionItemKind = { Module = 9 } }
    vim.treesitter.get_node = function() return nil end
  end)

  after_each(function()
    vim.system = original_system
    vim.api.nvim_buf_get_text = original_get_text
    vim.treesitter.get_node = original_get_node
    package.loaded["blink.cmp.types"] = original_types
  end)

  local cases = {
    { description = "package search", line = '"foo": ""', col = 4, latest = false, command = "search" },
    { description = "version list", line = '"foo": ""', col = 8, latest = false, command = "info" },
    { description = "latest version", line = '"foo": ""', col = 8, latest = true, command = "info" },
  }
  for _, case in ipairs(cases) do
    it("returns no items after a failed " .. case.description, function()
      vim.api.nvim_buf_get_text = function() return { case.line } end
      vim.system = function(cmd, _, on_exit)
        assert.equal(case.command, cmd[2])
        on_exit({ code = 1 })
      end
      local results = {}
      source.new({ only_latest_version = case.latest }):get_completions({ cursor = { 1, case.col } }, function(result)
        table.insert(results, result)
      end)
      assert.same({ { items = {}, is_incomplete_backward = true, is_incomplete_forward = true } }, results)
    end)
  end
end)
