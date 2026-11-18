require "../spec_helper"

class ForwardedProcProbe
  getter events = [] of String

  def receiver
    @events << "receiver"
    self
  end

  def positional
    @events << "positional"
    1
  end

  def named
    @events << "named"
    2
  end

  def predicate
    @events << "predicate"
    ->(n : Int32) { @events << "yield"; n == 3 }
  end

  def accept(value : Int32, *, n : Int32, &block : Int32 -> Bool)
    @events << "call"
    yield value + n
  end
end

describe ForwardedProc do
  def check_number(n : Int32, &block : Int32 -> Bool)
    yield n
  end

  test "forwarded false predicate fails with a receiver" do
    numbers = [1, 2]
    predicate = ->(n : Int32) { n > 10 }
    assert_raises(Microtest::AssertionFailure) do
      assert numbers.any?(&predicate)
    end
  end

  test "forwarded true predicate passes with a receiver" do
    numbers = [1, 2]
    predicate = ->(n : Int32) { n == 2 }
    assert numbers.any?(&predicate)
  end

  test "forwarded false predicate fails without an explicit receiver" do
    predicate = ->(n : Int32) { n > 10 }
    assert_raises(Microtest::AssertionFailure) do
      assert check_number(1, &predicate)
    end
  end

  test "forwarded true predicate passes without an explicit receiver" do
    predicate = ->(n : Int32) { n == 2 }
    assert check_number(2, &predicate)
  end

  test "evaluates receiver arguments and proc once in order" do
    control = ForwardedProcProbe.new
    control_result = control.receiver.accept(control.positional, n: control.named, &control.predicate)
    assert control_result

    probe = ForwardedProcProbe.new
    assert probe.receiver.accept(probe.positional, n: probe.named, &probe.predicate)
    assert probe.events == control.events
    assert probe.events.count("predicate") == 1
  end
end
