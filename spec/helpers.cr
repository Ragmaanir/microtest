require "json"

module Helpers
  class MicrotestJsonResult
    getter status : Process::Status
    getter json : JSON::Any

    def initialize(@status, @json)
    end

    def success?
      status.success? && json["success"] == true && json["aborted"] == false
    end
  end

  class MicrotestStdoutResult
    getter status : Process::Status
    getter stdout : String
    getter stderr : String

    def initialize(@status, @stdout, @stderr)
    end

    def success?
      status.success?
    end

    def to_s(io : IO)
      if success?
        io << stdout
      else
        io << stderr
        io << stdout
      end
    end
  end

  # Keep the ANSI output for SVG generation and reproducible rendering checks.
  def self.save_console_output(result : MicrotestStdoutResult, target : String)
    File.write("assets/#{target}.ansi", result.to_s)
  end

  def self.fix_asset_permissions(file : String)
    ownership = `stat -c "%u:%g" assets`.strip

    system(%[sudo chown "#{ownership}" assets/#{file}])
  end

  def self.run_and_record_specs
    output = IO::Memory.new
    err = IO::Memory.new

    s = Process.run("crystal", ["spec"], {
      "ASSETS"           => "true",
      "BACKTRACE_ERRORS" => "true",
    }, output: output, error: err)

    result = MicrotestStdoutResult.new(s, output.to_s, err.to_s)

    puts output.to_s

    save_console_output(result, "spec")

    raise "Specs failed" if !result.success?
  end

  DOCKER_IMAGE_NAME = "microtest-utils"

  def self.build_docker_image
    system("sudo", ["docker", "build", ".", "-t", DOCKER_IMAGE_NAME])
  end

  def self.run_in_docker(cmd : String)
    system("sudo", [
      "docker", "run", "-v", "#{Dir.current}/assets:/root/",
      DOCKER_IMAGE_NAME,
      "/bin/sh", "-c",
      cmd,
    ]) || raise("Failed: #{cmd}")
  end
end
