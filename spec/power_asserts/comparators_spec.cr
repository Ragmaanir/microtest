require "./helpers"

describe PowerAssertComparators do
  include PowerAssertSpecHelpers

  class OddComparator
    def ==
      false
    end

    def ==(*, other : Int32)
      false
    end

    def ==(other : Int32, *, tolerance : Int32)
      false
    end

    def inspect(io : IO)
      io << "odd"
    end
  end

  test "zero argument comparator keeps the assertion failure" do
    error = failure(OddComparator.new.==)
    assert error.message.not_nil!.includes?("odd.==")
  end

  test "named comparator keeps the assertion failure and its argument" do
    error = failure(OddComparator.new.==(other: 123))
    assert error.message.not_nil!.includes?("odd.==(other: 123)")
  end

  test "mixed comparator prints all arguments" do
    error = failure(OddComparator.new.==(7, tolerance: 2))
    assert error.message.not_nil!.includes?("odd.==(7, tolerance: 2)")
  end
end
