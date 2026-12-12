require "./spec_helper"

private struct PointForAwesomePrint
  def initialize(@x : Int32, @y : Int32)
  end
end

private struct ManyFieldsStructForAwesomePrint
  def initialize(
    @i : Int32 = 9,
    @h : Int32 = 8,
    @g : Int32 = 7,
    @f : Int32 = 6,
    @e : Int32 = 5,
    @d : Int32 = 4,
    @c : Int32 = 3,
    @b : Int32 = 2,
    @a : Int32 = 1,
  )
  end
end

private struct MethodWithMetadataForAwesomePrint
  def initialize(
    @name : String = "call",
    @return_type : String = "String",
    @visibility : Symbol = :public,
    @filename : String = "example.cr",
  )
  end

  def inspect(io : IO)
    io << "def " << @name << "() : " << @return_type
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

  it "limits single line struct fields while preserving the head and tail" do
    output = AwesomePrint.format(ManyFieldsStructForAwesomePrint.new, multiline: false, limit: 5)

    output.should eq("ManyFieldsStructForAwesomePrint { @i = 9, @h = 8, .., @b = 2, @a = 1 }")
  end

  it "sorts single line struct fields before limiting them" do
    output = AwesomePrint.format(ManyFieldsStructForAwesomePrint.new, multiline: false, limit: 5, order: :sorted)

    output.should eq("ManyFieldsStructForAwesomePrint { @a = 1, @b = 2, .., @h = 8, @i = 9 }")
  end

  it "preserves every single line struct field when no limit is set" do
    output = AwesomePrint.format(ManyFieldsStructForAwesomePrint.new, multiline: false)

    output.should eq("ManyFieldsStructForAwesomePrint { @i = 9, @h = 8, @g = 7, @f = 6, @e = 5, @d = 4, @c = 3, @b = 2, @a = 1 }")
  end

  [2, 100].each do |limit|
    it "preserves single line struct fields when limit #{limit} does not truncate them" do
      output = AwesomePrint.format(PointForAwesomePrint.new(3, 4), multiline: false, limit: limit)

      output.should eq("PointForAwesomePrint { @x = 3, @y = 4 }")
    end
  end

  it "limits custom inspect struct fields on a single line in raw mode" do
    output = AwesomePrint.format(MethodWithMetadataForAwesomePrint.new, multiline: false, raw: true, limit: 3)

    output.should eq("MethodWithMetadataForAwesomePrint { @name = \"call\", .., @filename = \"example.cr\" }")
  end

  it "shows only an omission marker when a single line struct has a limit of one" do
    output = AwesomePrint.format(PointForAwesomePrint.new(3, 4), multiline: false, limit: 1)

    output.should eq("PointForAwesomePrint { .. }")
  end

  it "preserves custom inspect representations when a single line field limit is set" do
    output = AwesomePrint.format(MethodWithMetadataForAwesomePrint.new, multiline: false, limit: 1)

    output.should eq("def call() : String")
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
