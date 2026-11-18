require "./helpers"

describe PowerAssertKeywordSplats do
  include PowerAssertSpecHelpers

  class KeywordProbe
    getter events = [] of String

    def receiver
      @events << "receiver"
      self
    end

    def positional
      @events << "positional"
      1
    end

    def options
      @events << "options"
      {n: 2}
    end

    def named
      @events << "named"
      3
    end

    def accept(value : Int32, *, n : Int32, extra : Int32)
      @events << "call"
      value + n + extra == 6
    end

    def with_block(*, n : Int32, &block : Int32 -> Bool)
      yield n
    end
  end

  def accept(*, n : Int32)
    n == 1
  end

  def accept_many(*, n : Int32, label : String)
    n == 1 && label == "ok"
  end

  def ignore_options(**options)
    options.empty?
  end

  def option_keys(**options)
    options.keys
  end

  test "splat can pass or fail and show its named values" do
    opts = {n: 1}
    assert accept(**opts)
    opts = {n: 2}
    error = failure(accept(**opts))
    assert error.message.not_nil!.includes?("accept(n: 2)")
  end

  test "multiple splats retain heterogeneous values" do
    first = {n: 1}
    second = {label: "ok"}
    assert accept_many(**first, **second)
  end

  test "explicit named arguments combine with splats" do
    opts = {n: 1}
    assert accept_many(**opts, label: "ok")
  end

  test "empty splat works" do
    opts = NamedTuple.new
    assert ignore_options(**opts)
  end

  test "splat preserves keyword order" do
    first = {n: 1}
    second = {label: "ok"}
    expected = option_keys(**first, **second, extra: 3)
    assert option_keys(**first, **second, extra: 3) == expected
  end

  test "splat preserves argument evaluation order and count" do
    control = KeywordProbe.new
    result = control.receiver.accept(control.positional, **control.options, extra: control.named)
    assert result
    probe = KeywordProbe.new
    assert probe.receiver.accept(probe.positional, **probe.options, extra: probe.named)
    assert probe.events == control.events
    assert probe.events.count("options") == 1
  end

  test "splat preserves forwarded and inline blocks" do
    probe = KeywordProbe.new
    opts = {n: 2}
    predicate = ->(n : Int32) { n == 2 }
    assert probe.with_block(**opts, &predicate)
    assert probe.with_block(**opts) { |n| n == 2 }
    opts = {n: 3}
    failure(probe.with_block(**opts, &predicate))
  end

  test "splat keeps duplicate keyword errors" do
    result, _stdout, stderr = run_block do
      describe DuplicateKeyword do
        test "duplicate" do
          opts = {path: "first"}
          assert File.exists?(**opts, path: "second")
        end
      end
    end
    assert !result.success?
    assert stderr.to_s.includes?("duplicate key: path")
  end
end
