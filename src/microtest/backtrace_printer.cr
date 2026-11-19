module Microtest
  def self.find_crystal_root_path(backtrace = caller) : String?
    # find the backtrace entry for crystals main method
    first_entry = backtrace.reverse.find { |l| %r{in 'main'} === l }
    return unless first_entry

    # file:line:column in 'symbol'
    # (backtraces on MSVC do not have column numbers)
    raw_path, _, _ = first_entry.partition(" in '")
    raw_path, _, _ = raw_path.rpartition(":")
    {% unless flag?(:msvc) %}
      raw_path, _, _ = raw_path.rpartition(":")
    {% end %}

    parts = Path.new(raw_path).parts

    # Move up from /???/crystal-1.16.0-1/share/crystal/src/crystal/system/unix/main.cr
    while parts.last? != "src"
      return if parts.empty?
      parts.pop
    end

    Path.new(parts).to_s
  end

  CRYSTAL_DIR      = find_crystal_root_path
  PROJECT_DIR      = Dir.current
  PROJECT_LIB_DIR  = File.join(PROJECT_DIR, "lib")
  PROJECT_SRC_DIR  = File.join(PROJECT_DIR, "src")
  PROJECT_SPEC_DIR = File.join(PROJECT_DIR, "spec")

  # e.g.: "spec/spec_helper.cr:64:1 in '__crystal_main'"
  # (backtraces on MSVC do not have column numbers)
  BACKTRACE_LINE_REGEX =
    {% if flag?(:msvc) %}
      /\A(?<file>.+):(?<line>\d+) in \'(?<func>\S+)\'\z/
    {% else %}
      /\A(?<file>.+):(?<line>\d+):(?<column>\d+) in \'(?<func>\S+)\'\z/
    {% end %}

  class BacktracePrinter
    record(Entry, kind : Symbol, path : String, line : Int32, func : String)

    def self.classify_path(path : String) : Symbol
      crystal_dir = CRYSTAL_DIR
      case
      when path.starts_with?(PROJECT_LIB_DIR)            then :lib
      when path.starts_with?(PROJECT_SRC_DIR)            then :app
      when path.starts_with?(PROJECT_SPEC_DIR)           then :spec
      when crystal_dir && path.starts_with?(crystal_dir) then :crystal
      when path.starts_with?("eval")                     then :eval
      else                                                    :unknown
      end
    end

    def self.simplify_path(path : String)
      kind = classify_path(path)

      simple_path = case kind
                    when :lib     then path.sub(PROJECT_LIB_DIR, "LIB: lib")
                    when :app     then path.sub(PROJECT_SRC_DIR, "APP: src")
                    when :spec    then path.sub(PROJECT_SPEC_DIR, "SPEC: spec")
                    when :crystal then path.sub(CRYSTAL_DIR.not_nil!, "CRY: ")
                    when :eval    then "EVAL: #{path}"
                    when :unknown
                      {% if env("BACKTRACE_ERRORS") %}
                        Microtest.bug("Path in backtrace could not be classified: #{path}")
                      {% else %}
                        "???: #{path}"
                      {% end %}
                    else Microtest.bug("Case not implemented: #{kind} for #{path}")
                    end

      {kind, simple_path}
    end

    def call(backtrace : Array(String), highlight : String? = nil, colorize : Bool = Termart.color_default?) : String
      entries = simplify(backtrace)
      if entries.empty?
        return backtrace.empty? ? "(no backtrace)\n" : backtrace.join("\n") + "\n"
      end

      list = entries.map do |entry|
        Termart.string(colorize) { |t|
          t.w(entry.path, fg: BACKTRACE_KIND_COLORS[entry.kind])

          t.w(":", entry.line.to_s, " ", fg: DARK_GRAY)

          m = Colorize::Mode::None
          m = Colorize::Mode::Bold if highlight && entry.func.includes?(highlight)

          case entry.kind
          when :app, :spec then t.w(entry.func, fg: YELLOW, m: m)
          else                  t.w(entry.func, fg: DARK_GRAY, m: m)
          end
        }
      end

      Termart.string(colorize) { |t| t.grouped_lines(list, DARK_GRAY) }
    end

    BACKTRACE_KIND_COLORS = {
      :app     => LIGHT_MAGENTA,
      :spec    => LIGHT_MAGENTA,
      :eval    => DARK_GRAY,
      :crystal => DARK_GRAY,
      :lib     => MAGENTA,
      :unknown => CYAN,
    }

    def simplify(backtrace : Array(String)) : Array(Entry)
      entries = [] of Entry

      backtrace.each do |l|
        if m = BACKTRACE_LINE_REGEX.match(l)
          file = m["file"]
          line = m["line"].to_i
          # column = m["column"]
          func = m["func"]

          entries << Entry.new(
            *self.class.simplify_path(File.expand_path(file)),
            line,
            func
          )
        end
      end

      entries.reverse
    end
  end
end
