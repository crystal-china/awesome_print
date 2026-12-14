require "./spec_helper"

private def strip_ansi(value : String) : String
  value.gsub(/\e\[[\d;]+m/, "")
end

private class ExplosiveToH
  def to_h
    raise "omitted element should not be formatted"
  end
end

describe AwesomePrint::Formatters::ArrayFormatter do
  it "formats empty NoReturn arrays through format and ap!" do
    values = [] of NoReturn
    previous_output = AwesomePrint.output
    begin
      [false, true].each do |multiline|
        AwesomePrint.format(values, multiline: multiline).should eq("[]")
        output = IO::Memory.new
        AwesomePrint.output = output
        ap!(values, multiline: multiline, colors_enabled: false).should be(values)
        output.to_s.should end_with("\n[]\n")
      end
    ensure
      AwesomePrint.output = previous_output
    end
  end

  it "preserves nonempty arrays in unions with empty NoReturn arrays" do
    [false, true].each do |empty|
      values = empty ? [] of NoReturn : [1]
      AwesomePrint.format(values, multiline: false).should eq(empty ? "[]" : "[ 1 ]")
    end
  end

  it "formats arrays across multiple lines with indexes" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false)
    output = AwesomePrint::Formatters::ArrayFormatter.new([1, 2, 3], inspector).format

    output.should eq <<-TEXT
[
  [0] 1,
  [1] 2,
  [2] 3
]
TEXT
  end

  it "formats arrays on a single line when multiline is disabled" do
    inspector = AwesomePrint::Inspector.new(multiline: false, colors_enabled: false)
    output = AwesomePrint::Formatters::ArrayFormatter.new([1, 2, 3], inspector).format

    output.should eq("[ 1, 2, 3 ]")
  end

  it "applies output limiting to long single line arrays" do
    inspector = AwesomePrint::Inspector.new(multiline: false, limit: 5, colors_enabled: false)
    output = AwesomePrint::Formatters::ArrayFormatter.new([1, 2, 3, 4, 5, 6, 7], inspector).format

    output.should eq("[ 1, 2, .., 6, 7 ]")
  end

  it "applies output limiting to long arrays" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2, limit: 5, colors_enabled: false)
    output = AwesomePrint::Formatters::ArrayFormatter.new([1, 2, 3, 4, 5, 6, 7], inspector).format

    output.should eq <<-TEXT
[
  [0] 1,
  [1] 2,
  [2] .. [4],
  [5] 6,
  [6] 7
]
TEXT
  end

  it "does not format omitted multiline elements when limit is applied" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2, limit: 5, colors_enabled: false)
    output = AwesomePrint::Formatters::ArrayFormatter.new([1, 2, ExplosiveToH.new, ExplosiveToH.new, ExplosiveToH.new, 6, 7], inspector).format

    output.should eq <<-TEXT
[
  [0] 1,
  [1] 2,
  [2] .. [4],
  [5] 6,
  [6] 7
]
TEXT
  end

  it "does not format omitted single line elements when limit is applied" do
    inspector = AwesomePrint::Inspector.new(multiline: false, limit: 5, colors_enabled: false)
    output = AwesomePrint::Formatters::ArrayFormatter.new([1, 2, ExplosiveToH.new, ExplosiveToH.new, ExplosiveToH.new, 6, 7], inspector).format

    output.should eq("[ 1, 2, .., 6, 7 ]")
  end

  it "keeps nested array closing brackets indented to the current level" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false)
    output = AwesomePrint::Formatters::ArrayFormatter.new([1, [2, 3], 4], inspector).format

    output.should eq <<-TEXT
[
  [0] 1,
  [1] [
    [0] 2,
    [1] 3
  ],
  [2] 4
]
TEXT
  end

  it "keeps array wrapper text stable when colors are enabled" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2)
    output = AwesomePrint::Formatters::ArrayFormatter.new([1, 2, 3], inspector).format

    strip_ansi(output).should eq <<-TEXT
[
  [0] 1,
  [1] 2,
  [2] 3
]
TEXT
  end
end
