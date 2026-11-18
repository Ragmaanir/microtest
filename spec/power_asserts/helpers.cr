require "../spec_helper"

module PowerAssertSpecHelpers
  private macro failure(expression)
    begin
      assert {{expression}}
      raise "expected an assertion failure"
    rescue error : Microtest::AssertionFailure
      error
    end
  end
end
