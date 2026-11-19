require "./spec_helper"

class MissingYieldFixture < Microtest::Test
  def around_hooks(&block)
  end
end

describe HookExecution do
  test "an around hook must execute the test" do
    ctx = Microtest::ExecutionContext.new([] of Microtest::Reporter, [] of Microtest::Test.class, 1_u32)
    executed = false
    MissingYieldFixture.new(ctx).run_test(self.class.test_methods.first) { executed = true }
    assert !executed
    assert !ctx.success?
    assert ctx.aborted?
    assert ctx.results.first.is_a?(Microtest::TestAbortion)
    assert ctx.abortion_info.not_nil!.exception.message == "Around hook did not execute the test"
  end
end
