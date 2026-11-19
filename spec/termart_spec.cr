require "./spec_helper"

describe Microtest::Termart do
  def grouped_lines(*args, colorize = false)
    String.build { |io|
      t = Termart.new(io, colorize)
      t.grouped_lines(*args)
    }
  end

  test "grouped_lines without color" do
    res = grouped_lines(["A: aaa"], RED)

    assert res == %{◆ A: aaa\n}

    res = grouped_lines(["A: aaa", "B: bbb", "C: ccc"], WHITE)

    assert res == <<-STR
    ┏ A: aaa
    ┃ B: bbb
    ┗ C: ccc\n
    STR
  end

  test "grouped_lines with color" do
    res = grouped_lines(["A: aaa"], RED, colorize: true)

    # Crystal versions use either a full reset (0) or a foreground reset (39).
    assert res.gsub("\e[0m", "\e[39m") == %{\e[38;2;220;0;0m◆\e[39m A: aaa\n}

    res = grouped_lines(["A: aaa", "B: bbb", "C: ccc"], RED, colorize: true)

    assert res.gsub("\e[0m", "\e[39m") == <<-STR
    \e[38;2;220;0;0m┏\e[39m A: aaa
    \e[38;2;220;0;0m┃\e[39m B: bbb
    \e[38;2;220;0;0m┗\e[39m C: ccc\n
    STR
  end
end
