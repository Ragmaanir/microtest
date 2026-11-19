module Microtest
  class CleanupErrors < Exception
    getter exceptions : Array(Exception)

    def initialize(local : Exception, inherited : Exception)
      @exceptions = [local, inherited].flat_map do |error|
        error.is_a?(CleanupErrors) ? error.exceptions : [error]
      end
      super("#{@exceptions.size} cleanup hooks failed")
    end
  end

  abstract class TestException < Exception
    def initialize(msg : String)
      super(msg)
    end
  end

  class AssertionFailure < TestException
    getter file : String
    getter line : Int32

    def initialize(msg, @file, @line)
      super(msg)
    end
  end

  class SkipException < TestException
    getter file : String
    getter line : Int32

    def initialize(msg, @file, @line)
      super(msg)
    end
  end

  class UnexpectedError < TestException
    getter exception : Exception

    def initialize(@exception)
      super("Unexpected error: #{exception}")
    end
  end
end
