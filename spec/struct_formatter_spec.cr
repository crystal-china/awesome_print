require "./spec_helper"

private struct PointForAwesomePrint
  def initialize(@x : Int32, @y : Int32)
  end
end

private struct MethodLikeForAwesomePrint
  def initialize(@name : String)
  end

  def inspect(io : IO)
    io << "def " << @name << "()"
  end
end

private struct RichMethodLikeForAwesomePrint
  def initialize(@name : String = "pretty_inspect")
  end

  def inspect(io : IO)
    io << "def " << @name << %((width = 79, newline = "\\n", indent = 0) : String)
  end
end

private struct CustomInspectForAwesomePrint
  def inspect(io : IO)
    io << "custom domain value"
  end
end

private def strip_ansi(value : String) : String
  value.gsub(/\e\[[\d;]+m/, "")
end

describe AwesomePrint::Formatters::StructFormatter do
  it "formats structs with instance variables across multiple lines" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false)
    output = AwesomePrint::Formatters::StructFormatter.new(PointForAwesomePrint.new(3, 4), inspector).format

    output.should eq <<-TEXT
PointForAwesomePrint {
  @x = 3,
  @y = 4
}
TEXT
  end

  [2, 3, 100].each do |limit|
    it "preserves all fields and indentation when limit #{limit} does not truncate the struct" do
      output = AwesomePrint.format(PointForAwesomePrint.new(3, 4), indent_size: 2, limit: limit)

      output.should eq <<-TEXT
PointForAwesomePrint {
  @x = 3,
  @y = 4
}
TEXT
    end
  end

  it "keeps truncating multiline struct fields when the limit is smaller than the field count" do
    output = AwesomePrint.format(PointForAwesomePrint.new(3, 4), indent_size: 2, limit: 1)

    output.should eq <<-TEXT
PointForAwesomePrint {
  @x = 3 .. @y = 4
}
TEXT
  end

  it "expands custom inspect structs in raw mode with a large limit" do
    output = AwesomePrint.format(MethodLikeForAwesomePrint.new("ccc"), indent_size: 2, raw: true, limit: 100)

    output.should eq <<-TEXT
MethodLikeForAwesomePrint {
  @name = "ccc"
}
TEXT
  end

  it "formats structs on a single line when multiline is disabled" do
    inspector = AwesomePrint::Inspector.new(multiline: false, colors_enabled: false)
    output = AwesomePrint::Formatters::StructFormatter.new(PointForAwesomePrint.new(3, 4), inspector).format

    output.should eq("PointForAwesomePrint { @x = 3, @y = 4 }")
  end

  it "sorts struct ivars by name when order is sorted" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false, order: :sorted)
    output = AwesomePrint::Formatters::StructFormatter.new(PointForAwesomePrint.new(3, 4), inspector).format

    output.index("@x = 3").not_nil!.should be < output.index("@y = 4").not_nil!
  end

  it "keeps struct wrapper text stable when colors are enabled" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2)
    output = AwesomePrint::Formatters::StructFormatter.new(PointForAwesomePrint.new(3, 4), inspector).format

    strip_ansi(output).should eq <<-TEXT
PointForAwesomePrint {
  @x = 3,
  @y = 4
}
TEXT
  end

  it "prefers a custom inspect representation for domain structs" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: false, indent_size: 2)
    output = AwesomePrint::Formatters::StructFormatter.new(MethodLikeForAwesomePrint.new("ccc"), inspector).format

    output.should eq("def ccc()")
  end

  it "adds light syntax coloring to method-like inspect representations" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2)
    output = AwesomePrint::Formatters::StructFormatter.new(RichMethodLikeForAwesomePrint.new, inspector).format

    strip_ansi(output).should eq %(def pretty_inspect(width = 79, newline = "\\n", indent = 0) : String)
    output.should contain(AwesomePrint::Colors.keyword("def"))
    output.should contain(AwesomePrint::Colors.symbol("pretty_inspect"))
    output.should contain(AwesomePrint::Colors.string(%("\\n")))
    output.should contain(AwesomePrint::Colors.class("String"))
  end

  it "leaves non-method custom inspect representations unchanged" do
    inspector = AwesomePrint::Inspector.new(indent_size: 2)
    output = AwesomePrint::Formatters::StructFormatter.new(CustomInspectForAwesomePrint.new, inspector).format

    output.should eq("custom domain value")
  end

  it "keeps raw mode on the ivar expansion path for custom inspect structs" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: false, indent_size: 2, raw: true)
    output = AwesomePrint::Formatters::StructFormatter.new(MethodLikeForAwesomePrint.new("ccc"), inspector).format

    output.should eq <<-TEXT
MethodLikeForAwesomePrint {
  @name = "ccc"
}
TEXT
  end
end
