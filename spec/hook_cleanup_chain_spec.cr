require "./spec_helper"

class GlobalCleanupChainFixture < Microtest::Test
  getter calls = [] of Symbol

  def initialize(context, @errors : Hash(Symbol, Exception), @setup_error : Exception? = nil)
    super(context)
  end

  def before_hooks
    if error = @setup_error
      raise error
    end
  end

  def cleanup_hook(name : Symbol)
    @calls << name
    if error = @errors[name]?
      raise error
    end
  end

  def after_hooks
    cleanup_hook(:global)
  end
end

class ParentCleanupChainFixture < GlobalCleanupChainFixture
  after { cleanup_hook(:parent) }
end

class LocalCleanupChainFixture < ParentCleanupChainFixture
  after { cleanup_hook(:local) }
end

describe HookCleanupChain do
  {% for phase in ["passing body", "failed setup", "failed body"] %}
    test "all cleanup failure combinations with {{phase.id}}" do
      8.times do |mask|
        errors = {} of Symbol => Exception
        [:local, :parent, :global].each_with_index do |name, index|
          errors[name] = Exception.new("#{name} cleanup failed") if mask.bit(index) == 1
        end
        setup_error = {{phase == "failed setup"}} ? Exception.new("setup failed") : nil
        body_error = Microtest::AssertionFailure.new("body failed", __FILE__, __LINE__)
        terminal = IO::Memory.new
        json = IO::Memory.new
        ctx = Microtest::ExecutionContext.new([
          Microtest::ErrorListReporter.new(terminal),
          Microtest::JsonSummaryReporter.new(json),
        ] of Microtest::Reporter, [] of Microtest::Test.class, 1)
        fixture = LocalCleanupChainFixture.new(ctx, errors, setup_error)
        executed = false

        fixture.run_test(self.class.test_methods.first) do
          executed = true
          {% if phase == "failed body" %}
            raise body_error
          {% end %}
        end
        ctx.finished
        result = JSON.parse(json.to_s)
        output = uncolor(terminal.to_s)

        assert fixture.calls == [:local, :parent, :global]
        assert executed == {{phase != "failed setup"}}
        assert ctx.success? == (errors.empty? && {{phase == "passing body"}})
        assert ctx.aborted? == (!errors.empty? || {{phase == "failed setup"}})
        {% if phase == "failed body" %}
          assert ctx.results.first.as(Microtest::TestFailure).exception.same?(body_error)
          assert output.includes?("body failed")
        {% elsif phase == "failed setup" %}
          assert ctx.results.first.is_a?(Microtest::TestAbortion)
          assert ctx.abortion_info.not_nil!.exception.same?(setup_error)
          assert result["abortion"]["message"] == "setup failed"
          assert output.includes?("setup failed")
        {% else %}
          assert ctx.results.first.is_a?(Microtest::TestSuccess)
        {% end %}

        unless errors.empty?
          info = ctx.abortion_info.not_nil!
          cleanup = {{phase == "failed setup"}} ? info.cleanup_exception.not_nil! : info.exception
          serialized = {{phase == "failed setup"}} ? result["abortion"]["cleanup_exception"] : result["abortion"]
          if errors.size == 1
            assert cleanup.same?(errors.values.first)
            assert serialized["message"] == cleanup.message
            assert serialized["backtrace"] == JSON.parse(cleanup.backtrace.to_json)
          else
            group = cleanup.as(Microtest::CleanupErrors)
            assert group.exceptions.size == errors.size
            group.exceptions.zip(errors.values).each_with_index do |(actual, expected), index|
              assert actual.same?(expected)
              entry = serialized["exceptions"][index]
              assert entry["message"] == expected.message
              assert entry["class"] == expected.class.name
              assert entry["backtrace"] == JSON.parse(expected.backtrace.to_json)
            end
          end
          errors.each do |name, error|
            assert error.backtrace.any?(&.includes?("cleanup_hook"))
            assert output.scan(/#{name} cleanup failed/).size == 1
          end
          assert output.includes?("cleanup_hook")
        end
      end
    end
  {% end %}

  test "global after macro runs after a failing local hook" do
    result = record_test_json do
      Microtest.after { raise "global cleanup failed" }

      describe CleanupChain do
        after { raise "local cleanup failed" }
        test("passing body") { assert true }
      end
    end

    assert !result.success?
    assert result.json["aborted"] == true
    errors = result.json["abortion"]["exceptions"].as_a
    assert errors.map(&.["message"].as_s) == ["local cleanup failed", "global cleanup failed"]
    assert errors.all? { |error| error["backtrace"].as_a.any?(&.as_s.includes?("after_hooks")) }
  end
end
