local source = require("blink-cmp-npm")

local empty_response = { items = {}, is_incomplete_backward = true, is_incomplete_forward = true }

describe("get_completions", function()
  local original_system, original_get_text, original_get_node, original_types

  before_each(function()
    original_system = vim.system
    original_get_text = vim.api.nvim_buf_get_text
    original_get_node = vim.treesitter.get_node
    original_types = package.loaded["blink.cmp.types"]
    package.loaded["blink.cmp.types"] = { CompletionItemKind = { Module = 9 } }
    vim.treesitter.get_node = function()
      return nil
    end
  end)

  after_each(function()
    vim.system = original_system
    vim.api.nvim_buf_get_text = original_get_text
    vim.treesitter.get_node = original_get_node
    package.loaded["blink.cmp.types"] = original_types
  end)

  local function get_completions(params)
    vim.api.nvim_buf_get_text = function()
      return { params.line }
    end
    vim.system = function(cmd, _, on_exit)
      assert(params.command or params.result, "npm should not be called")
      if params.command then
        assert.equal(params.command, cmd[2])
      end
      on_exit(params.result or { code = 1 })
    end
    local results = {}
    source
      .new({ only_latest_version = params.latest or false })
      :get_completions({ cursor = { 1, params.col } }, function(result)
        table.insert(results, result)
      end)
    return results
  end

  local failure_cases = {
    { description = "a failed package search", line = '"foo": ""', col = 4, command = "search" },
    { description = "a failed version list", line = '"foo": ""', col = 8, command = "info" },
    { description = "a failed latest version", line = '"foo": ""', col = 8, latest = true, command = "info" },
    {
      description = "an invalid package search output",
      line = '"foo": ""',
      col = 4,
      result = { code = 0, stdout = "not json" },
    },
    {
      description = "an invalid version list output",
      line = '"foo": ""',
      col = 8,
      result = { code = 0, stdout = "not json" },
    },
    {
      description = "an empty latest version output",
      line = '"foo": ""',
      col = 8,
      latest = true,
      result = { code = 0, stdout = "\n" },
    },
    { description = "a cursor after the version", line = '"foo": ""', col = 9 },
    { description = "a line without a name", line = "  }", col = 2 },
  }
  for _, case in ipairs(failure_cases) do
    it("returns no items after " .. case.description, function()
      assert.same({ empty_response }, get_completions(case))
    end)
  end

  it("returns no items outside of a dependencies node", function()
    local node = {
      type = function()
        return "object"
      end,
      parent = function()
        return nil
      end,
    }
    vim.treesitter.get_node = function()
      return node
    end
    assert.same({ empty_response }, get_completions({ line = '"foo": ""', col = 4 }))
  end)

  it("lists versions of a package with a single version", function()
    local results = get_completions({ line = '"foo": ""', col = 8, result = { code = 0, stdout = '"1.0.0"\n' } })
    assert.equal(1, #results)
    local labels = vim.tbl_map(function(item)
      return item.label
    end, results[1].items)
    table.sort(labels)
    assert.same({ "1.0.0", "^1.0.0", "~1.0.0" }, labels)
  end)

  local prefix_cases = {
    { description = "a caret", line = '"foo": "^"', col = 9, expected = { "^1.0.0" } },
    { description = "a tilde", line = '"foo": "~"', col = 9, expected = { "~1.0.0" } },
    { description = "a version without prefix", line = '"foo": "1"', col = 9, expected = { "1.0.0" } },
  }
  for _, case in ipairs(prefix_cases) do
    it("lists versions matching " .. case.description, function()
      local results = get_completions({ line = case.line, col = case.col, result = { code = 0, stdout = '["1.0.0"]' } })
      local labels = vim.tbl_map(function(item)
        return item.label
      end, results[1].items)
      assert.same(case.expected, labels)
    end)
  end
end)
