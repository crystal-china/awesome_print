require "./spec_helper"

private struct AlignmentStructForAwesomePrint
  def initialize(@a : Int32 = 1, @long_hidden_field : Int32 = 2, @z : Int32 = 3)
  end
end

private class AlignmentObjectForAwesomePrint
  def initialize(@a : Int32 = 1, @long_hidden_field : Int32 = 2, @z : Int32 = 3)
  end
end

describe "Truncated mapping alignment" do
  it "aligns retained hash keys without including an omitted long key" do
    value = {"a" => 1, "b" => 2, "long_hidden_key" => 3, "c" => 4, "d" => 5}
    inspector = AwesomePrint::Inspector.new(limit: 3, indent_size: 2, colors_enabled: false)
    expected = <<-TEXT
{
  "a" => 1,
  "b" .. "c",
  "d" => 5
}
TEXT

    inspector.awesome(value).should eq(expected)
    io = IO::Memory.new
    inspector.write_awesome(io, value)
    io.to_s.should eq(expected)
  end

  it "aligns retained named tuple keys without including an omitted long key" do
    value = {a: 1, b: 2, long_hidden_key: 3, c: 4, d: 5}

    AwesomePrint.format(value, limit: 3, indent_size: 2).should eq <<-TEXT
{
  a: 1,
  b: .. c:,
  d: 5
}
TEXT
  end

  it "aligns retained struct and object fields when only the head is shown" do
    {AlignmentStructForAwesomePrint.new, AlignmentObjectForAwesomePrint.new}.each do |value|
      output = AwesomePrint.format(value, limit: 2, indent_size: 2, object_id: false)

      output.should contain("\n  @a = 1,\n")
      output.should contain("\n  @long_hidden_field .. @z\n")
    end
  end
end
