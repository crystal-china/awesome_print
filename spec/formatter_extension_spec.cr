require "./spec_helper"

private module ExternalValueForAwesomePrint
end

private struct WrappedValueForAwesomePrint(T)
  include ExternalValueForAwesomePrint

  getter value : T

  def initialize(@value : T)
  end
end

class AwesomePrint::Formatter
  def format(value : WrappedValueForAwesomePrint) : String
    if inspector.raw
      AwesomePrint::Formatters::StructFormatter.new(value, inspector).format
    else
      inspector.awesome(value.value)
    end
  end
end

describe "Formatter extension integration" do
  it "uses the current color configuration when formatting an external type" do
    value = WrappedValueForAwesomePrint.new("hello")

    AwesomePrint.format(value).should eq(%("hello"))
    AwesomePrint.format(value, colors_enabled: true).should eq(AwesomePrint::Colors.string(%("hello")))
  end

  it "shares indentation and collection options with nested values" do
    group = {"values" => WrappedValueForAwesomePrint.new([1, 2, 3, 4, 5])}
    output = AwesomePrint.format(group, index: false, limit: 3, indent_size: 2)

    output.should eq <<-TEXT
{
  "values" => [
    1,
    ..,
    5
  ]
}
TEXT
  end

  it "uses the extension through ap! for direct values and nested collections" do
    value = WrappedValueForAwesomePrint.new(7)
    values = [value, WrappedValueForAwesomePrint.new("two")] of ExternalValueForAwesomePrint
    group = {"values" => WrappedValueForAwesomePrint.new([1, 2, 3, 4, 5])}
    output = IO::Memory.new
    previous_output = AwesomePrint.output

    begin
      AwesomePrint.output = output
      ap!(value, values, group, index: false, limit: 3, indent_size: 2, colors_enabled: false).should eq({value, values, group})

      output.to_s.should contain("\n7\n")
      output.to_s.should contain("[\n  7,\n  \"two\"\n]")
      output.to_s.should end_with("#{AwesomePrint.format(group, index: false, limit: 3, indent_size: 2)}\n")
    ensure
      AwesomePrint.output = previous_output
    end
  end

  it "falls back to struct fields in raw mode through format and ap!" do
    value = WrappedValueForAwesomePrint.new(7)
    rendered = AwesomePrint.format(value, raw: true, multiline: false)
    rendered.should eq("WrappedValueForAwesomePrint(Int32) { @value = 7 }")
    output = IO::Memory.new
    previous_output = AwesomePrint.output

    begin
      AwesomePrint.output = output
      ap!(value, raw: true, multiline: false, colors_enabled: false)

      output.to_s.should end_with("#{rendered}\n")
    ensure
      AwesomePrint.output = previous_output
    end
  end
end
