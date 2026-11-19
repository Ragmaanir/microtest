require "./spec_helper"

class CleanupFixture < Microtest::Test
  getter? cleaned_up = false

  def initialize(context, @setup_error : Exception? = nil, @cleanup_error : Exception? = nil)
    super(context)
  end

  def before_hooks
    if error = @setup_error
      raise error
    end
  end

  def after_hooks
    @cleaned_up = true
    if error = @cleanup_error
      raise error
    end
  end
end

describe HookCleanup do
  {% for setup_fails in [false, true] %}
    {% for cleanup_fails in [false, true] %}
      test "cleanup with setup failure={{setup_fails}} and cleanup failure={{cleanup_fails}}" do
        terminal = IO::Memory.new
        json = IO::Memory.new
        ctx = Microtest::ExecutionContext.new([
          Microtest::ErrorListReporter.new(terminal),
          Microtest::JsonSummaryReporter.new(json),
        ] of Microtest::Reporter, [] of Microtest::Test.class, 1)
        setup_error = {{setup_fails}} ? Exception.new("setup failed") : nil
        cleanup_error = {{cleanup_fails}} ? Exception.new("cleanup failed") : nil
        fixture = CleanupFixture.new(ctx, setup_error, cleanup_error)
        executed = false

        fixture.run_test(self.class.test_methods.first) { executed = true }
        ctx.finished
        result = JSON.parse(json.to_s)

        assert fixture.cleaned_up?
        assert executed == !{{setup_fails}}
        assert ctx.success? == !({{setup_fails}} || {{cleanup_fails}})
        {% if setup_fails %}
          assert ctx.results.first.is_a?(Microtest::TestAbortion)
        {% else %}
          assert ctx.results.first.is_a?(Microtest::TestSuccess)
        {% end %}
        {% if setup_fails || cleanup_fails %}
          info = ctx.abortion_info.not_nil!
          primary = (setup_error || cleanup_error).not_nil!
          assert info.exception.same?(primary)
          assert result["abortion"]["message"] == primary.message
          assert result["abortion"]["backtrace"] == JSON.parse(primary.backtrace.to_json)
          assert uncolor(terminal.to_s).includes?(primary.message.not_nil!)
          {% if setup_fails && cleanup_fails %}
            assert info.cleanup_exception.same?(cleanup_error)
            assert setup_error.not_nil!.backtrace.any?(&.includes?("before_hooks"))
            assert cleanup_error.not_nil!.backtrace.any?(&.includes?("after_hooks"))
            secondary = result["abortion"]["cleanup_exception"]
            assert secondary["message"] == "cleanup failed"
            assert secondary["class"] == "Exception"
            assert secondary["backtrace"] == JSON.parse(cleanup_error.not_nil!.backtrace.to_json)
            output = uncolor(terminal.to_s)
            assert output.includes?("Additionally, cleanup failed:")
            assert output.includes?("before_hooks")
            assert output.includes?("after_hooks")
          {% else %}
            assert info.cleanup_exception.nil?
            assert result["abortion"]["cleanup_exception"].raw.nil?
          {% end %}
        {% else %}
          assert ctx.abortion_info.nil?
          assert result["abortion"].raw.nil?
        {% end %}
      end
    {% end %}
  {% end %}

  test "test and cleanup failures are both preserved" do
    ctx = Microtest::ExecutionContext.new([] of Microtest::Reporter, [] of Microtest::Test.class, 1)
    body_error = Microtest::AssertionFailure.new("body failed", __FILE__, __LINE__)
    cleanup_error = Exception.new("cleanup failed")
    fixture = CleanupFixture.new(ctx, cleanup_error: cleanup_error)

    fixture.run_test(self.class.test_methods.first) { raise body_error }

    assert fixture.cleaned_up?
    assert !ctx.success?
    assert ctx.results.first.as(Microtest::TestFailure).exception.same?(body_error)
    assert ctx.abortion_info.not_nil!.exception.same?(cleanup_error)
    assert ctx.abortion_info.not_nil!.cleanup_exception.nil?
  end
end
