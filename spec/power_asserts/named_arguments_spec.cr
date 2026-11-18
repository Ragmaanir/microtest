require "./helpers"

describe PowerAssertNamedArguments do
  include PowerAssertSpecHelpers

  def reject(*, n)
    false
  end

  def mixed(value, *, n, label)
    false
  end

  test "named diagnostics show evaluated values" do
    value = 123456
    error = failure(reject(n: value))
    assert error.message.not_nil!.includes?("reject(n: 123456)")
  end

  test "mixed diagnostics show positional and named values" do
    value = 12
    error = failure(mixed(value + 1, n: value * 2, label: "x".upcase))
    assert error.message.not_nil!.includes?("mixed(13, n: 24, label: \"X\")")
  end
end
