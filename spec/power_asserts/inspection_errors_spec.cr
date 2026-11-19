require "./helpers"

describe PowerAssertInspectionErrors do
  include PowerAssertSpecHelpers

  class UninspectableError < Exception
    def inspect(io : IO)
      raise "must not inspect the inspection error"
    end

    def message : String?
      raise "must not query the inspection error's message"
    end
  end

  class Uninspectable
    getter inspections = 0

    def inspect(io : IO)
      @inspections += 1
      raise UninspectableError.new
    end

    def accepts?
      false
    end
  end

  def reject(*, n)
    false
  end

  def reject_positional(value)
    false
  end

  def explode(should_raise : Bool)
    raise ArgumentError.new("expression failed") if should_raise
    false
  end

  test "comparison inspection failures retain assertion type and location" do
    left = Uninspectable.new
    right = Uninspectable.new
    expected_line = __LINE__ + 1
    error = failure(left == right)
    assert error.file == __FILE__
    assert error.line == expected_line
    assert error.message.not_nil!.includes?("inspection failed:")
    assert left.inspections == 1
    assert right.inspections == 1
  end

  test "receiver inspection failures retain the assertion" do
    value = Uninspectable.new
    error = failure(value.accepts?)
    assert error.message.not_nil!.includes?("inspection failed:")
    assert value.inspections == 1
  end

  test "positional inspection failures retain the assertion" do
    value = Uninspectable.new
    error = failure(reject_positional(value))
    assert error.message.not_nil!.includes?("inspection failed:")
    assert value.inspections == 1
  end

  test "named inspection failures retain the assertion" do
    value = Uninspectable.new
    error = failure(reject(n: value))
    assert error.message.not_nil!.includes?("n: <inspection failed:")
    assert value.inspections == 1
  end

  test "array simplification handles inspection failure without retrying" do
    value = Uninspectable.new
    error = failure([value, 1].empty?)
    assert error.message.not_nil!.includes?("inspection failed:")
    assert value.inspections == 1
  end

  test "passing assertions do not inspect named values" do
    value = Uninspectable.new
    assert !reject(n: value)
    assert value.inspections == 0
  end

  test "exceptions from the asserted expression still propagate" do
    assert_raises(ArgumentError) do
      assert explode(true)
    end
  end

  class CountedInspection
    getter inspections = 0

    def inspect(io : IO)
      @inspections += 1
      io << "abcdefghijklmnop"
    end
  end

  test "array previews inspect only a bounded prefix" do
    value = CountedInspection.new
    wrapper = Microtest::PowerAssert::ValueWrapper.new(Array.new(20_000, value))
    assert wrapper.simplified_value(64) == "[abcdefghijklmnop, abcdefghijklmnop, abcdefghijklmnop]"
    assert value.inspections < 10
  end
end
