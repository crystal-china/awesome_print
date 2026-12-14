require "./spec_helper"

private def check_union_formatting(values, expected)
  previous_output = AwesomePrint.output
  begin
    values.each_with_index do |value, index|
      AwesomePrint.format(value, multiline: false).should eq(expected[index])

      io = IO::Memory.new
      AwesomePrint.output = io
      ap!(value, colors_enabled: false)
      io.to_s.should end_with("\n#{AwesomePrint.format(value)}\n")
    end
  ensure
    AwesomePrint.output = previous_output
  end
end

describe "Union formatter dispatch" do
  it "formats slices with different element types" do
    check_union_formatting([Slice[1], Slice["a"]], ["Slice[1]", %(Slice["a"])])
  end

  it "formats static arrays with different element types and sizes" do
    check_union_formatting([StaticArray[1], StaticArray["a", "b"]], ["StaticArray[1]", %(StaticArray["a", "b"])])
  end

  it "formats sets with different element types" do
    check_union_formatting([Set{1}, Set{"a"}], ["( 1 )", %(( "a" ))])
  end

  it "formats ranges with different endpoint types" do
    check_union_formatting([1..3, "a".."c"], ["1..3", %("a".."c")])
  end

  it "formats named tuples with different fields and value types" do
    check_union_formatting([{items: [1]}, {items: ["a"], name: "b"}], [%({ items: [ 1 ] }), %({ items: [ "a" ], name: "b" })])
  end

  it "formats empty and nonempty named tuples in the same union" do
    check_union_formatting([NamedTuple.new, {items: [1]}], ["{}", %({ items: [ 1 ] })])
  end
end
