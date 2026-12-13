require "./spec_helper"

private struct GroupedMethodForAwesomePrint
  def initialize(@name : String)
  end

  def inspect(io : IO)
    io << "def " << @name << "()"
  end
end

private def grouped_methods_for_awesome_print
  {
    "Foo"    => ["first", "second", "third", "fourth", "last"].map { |name| GroupedMethodForAwesomePrint.new(name) },
    "Baz"    => [GroupedMethodForAwesomePrint.new("baz")],
    "Bar"    => [GroupedMethodForAwesomePrint.new("bar")],
    "Object" => ["object_first", "object_second", "object_third", "object_fourth", "object_last"].map { |name| GroupedMethodForAwesomePrint.new(name) },
  }
end

private def expected_grouped_methods_output
  <<-TEXT
{
     "Foo" => [
    [0] def first(),
    [1] .. [3],
    [4] def last()
  ],
  "Baz" .. "Bar",
  "Object" => [
    [0] def object_first(),
    [1] .. [3],
    [4] def object_last()
  ]
}
TEXT
end

private def strip_ansi(value : String) : String
  value.gsub(/\e\[[\d;]+m/, "")
end

describe "Grouped method output" do
  [false, true].each do |colors_enabled|
    it "keeps omitted groups on their own line with colors_enabled: #{colors_enabled}" do
      output = AwesomePrint.format(grouped_methods_for_awesome_print, limit: 3, indent_size: 2, colors_enabled: colors_enabled)

      strip_ansi(output).should eq(expected_grouped_methods_output)
    end
  end

  it "uses the sorted owner range when groups are sorted" do
    output = AwesomePrint.format(grouped_methods_for_awesome_print, limit: 3, indent_size: 2, order: :sorted)

    output.should contain("\n     \"Bar\" => [\n    [0] def bar()\n  ],\n  \"Baz\" .. \"Foo\",\n  \"Object\" => [")
    output.should_not contain("def baz()")
    output.should_not contain("def first()")
  end

  it "shows only the owner range when all groups are omitted" do
    output = AwesomePrint.format(grouped_methods_for_awesome_print, limit: 1, indent_size: 2)

    output.should eq("{\n  \"Foo\" .. \"Object\"\n}")
  end

  it "hides method indices in omission lines when index is disabled" do
    output = AwesomePrint.format(grouped_methods_for_awesome_print, limit: 3, indent_size: 2, index: false)

    output.should eq <<-TEXT
{
     "Foo" => [
    def first(),
    ..,
    def last()
  ],
  "Baz" .. "Bar",
  "Object" => [
    def object_first(),
    ..,
    def object_last()
  ]
}
TEXT
  end

  it "keeps both levels of single line truncation compact" do
    output = AwesomePrint.format(grouped_methods_for_awesome_print, limit: 3, multiline: false)

    output.should eq(%({ "Foo" => [ def first(), .., def last() ], .., "Object" => [ def object_first(), .., def object_last() ] }))
  end

  it "prints the same grouped layout through ap!" do
    groups = grouped_methods_for_awesome_print
    output = IO::Memory.new
    previous_output = AwesomePrint.output

    begin
      AwesomePrint.output = output
      ap!(groups, limit: 3, indent_size: 2, colors_enabled: false).should be(groups)

      output.to_s.should end_with("#{expected_grouped_methods_output}\n")
    ensure
      AwesomePrint.output = previous_output
    end
  end
end
