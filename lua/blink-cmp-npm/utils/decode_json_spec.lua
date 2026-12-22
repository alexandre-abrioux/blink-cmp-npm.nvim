local decode_json = require("blink-cmp-npm.utils.decode_json")

describe("decode_json", function()
  it("should decode valid JSON", function()
    assert.are.same({ "1.0.0", "1.1.0" }, decode_json('["1.0.0","1.1.0"]'))
  end)

  it("should return nil on invalid JSON", function()
    assert.is_nil(decode_json("not json"))
  end)

  it("should return nil on missing input", function()
    assert.is_nil(decode_json(nil))
  end)
end)
