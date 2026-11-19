require "./helpers"

describe PowerAssertNoReturn do
  getter calls = 0

  def explode
    @calls += 1
    raise ArgumentError.new("original exception")
  end

  test "assert propagates NoReturn calls exactly once" do
    assert_raises(ArgumentError) { assert explode }
    assert calls == 1
  end

  test "assert propagates nested NoReturn calls" do
    assert_raises(ArgumentError) { assert explode == 1 }
    assert calls == 1
  end
end
