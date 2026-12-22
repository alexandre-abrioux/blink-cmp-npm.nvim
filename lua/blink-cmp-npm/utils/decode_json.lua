---@param str string?
---@return any
local function decode_json(str)
  local ok, decoded = pcall(vim.json.decode, str or "")
  if not ok then
    return nil
  end
  return decoded
end

return decode_json
