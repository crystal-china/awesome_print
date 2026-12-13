require "./spec_helper"

private class NestedObjectForAwesomePrint
  def initialize(@items : Array(Int32) = [1, 2])
  end
end

private struct NestedStructForAwesomePrint
  def initialize(
    @child : NestedObjectForAwesomePrint = NestedObjectForAwesomePrint.new,
    @table : Hash(Symbol, Int32) = {:value => 1},
    @tuple : NamedTuple(value: Int32) = {value: 2},
  )
  end
end

private def strip_ansi(value : String) : String
  value.gsub(/\e\[[\d;]+m/, "")
end

describe "Nested field indentation" do
  it "indents nested objects and mappings inside a struct" do
    value = NestedStructForAwesomePrint.new
    output = AwesomePrint.format(value, indent_size: 2, object_id: false)

    output.should eq <<-TEXT
NestedStructForAwesomePrint {
  @child = #<NestedObjectForAwesomePrint {
    @items = [
      [0] 1,
      [1] 2
    ]
  }>,
  @table = {
    value: 1
  },
  @tuple = {
    value: 2
  }
}
TEXT

    colored = AwesomePrint.format(value, indent_size: 2, object_id: false, colors_enabled: true)
    strip_ansi(colored).should eq(output)
  end

  it "preserves every nesting level when structs are inside an array" do
    value = [NestedStructForAwesomePrint.new]
    inspector = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false, object_id: false)
    output = inspector.awesome(value)

    output.should eq <<-TEXT
[
  [0] NestedStructForAwesomePrint {
    @child = #<NestedObjectForAwesomePrint {
      @items = [
        [0] 1,
        [1] 2
      ]
    }>,
    @table = {
      value: 1
    },
    @tuple = {
      value: 2
    }
  }
]
TEXT
    inspector.current_indentation.should eq(0)

    io = IO::Memory.new
    inspector.write_awesome(io, value)
    io.to_s.should eq(output)
    inspector.current_indentation.should eq(0)
  end

  it "keeps nested fields compact when multiline is disabled" do
    output = AwesomePrint.format(NestedStructForAwesomePrint.new, object_id: false, multiline: false)

    output.should eq("NestedStructForAwesomePrint { @child = #<NestedObjectForAwesomePrint { @items = [ 1, 2 ] }>, @table = { value: 1 }, @tuple = { value: 2 } }")
  end
end
