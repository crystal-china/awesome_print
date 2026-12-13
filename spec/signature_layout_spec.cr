require "./spec_helper"

private struct SignatureLayoutValue
  def initialize(@signature : String)
  end

  def inspect(io : IO)
    io << @signature
  end
end

describe "Method signature layout" do
  it "wraps long signatures at the default width with or without colors" do
    signature = %(private abstract def call(value : Hash(String, Array(Int32 | Nil)), label = "a,b(c)", state = :ready) : String)
    value = SignatureLayoutValue.new(signature)
    expected = <<-TEXT
private abstract def call(
    value : Hash(String, Array(Int32 | Nil)),
    label = "a,b(c)",
    state = :ready
) : String
TEXT

    AwesomePrint.format(value).should eq(expected)
    colored = AwesomePrint.format(value, colors_enabled: true)
    colored.gsub(/\e\[[\d;]*m/, "").should eq(expected)
    colored.should contain(AwesomePrint::Colors.keyword("abstract"))
    colored.should contain(AwesomePrint::Colors.symbol(":ready"))
  end

  it "leaves signatures unchanged when automatic layout is disabled" do
    signature = "def call(first : Hash(String, Array(Int32 | Nil)), second : Proc(Int32, String)) : Array(String)"
    value = SignatureLayoutValue.new(signature)

    AwesomePrint.format(value, width: nil).should eq(signature)
    AwesomePrint.format(value, width: 20, multiline: false).should eq(signature)
  end

  it "counts array indices and nesting when deciding whether a signature fits" do
    value = SignatureLayoutValue.new("def call(first : Int32, second : String)")
    output = AwesomePrint.format({"methods" => [value]}, width: 44, indent_size: 2)

    output.should eq <<-TEXT
{
  "methods" => [
    [0] def call(
      first : Int32,
      second : String
    )
  ]
}
TEXT
  end

  it "counts mapping key prefixes before formatting a value" do
    value = SignatureLayoutValue.new("def call(first : Int32, second : String)")
    output = AwesomePrint.format({method: value}, width: 42, indent_size: 2)

    output.should eq <<-TEXT
{
  method: def call(
    first : Int32,
    second : String
  )
}
TEXT
  end

  it "uses the same width for streamed ap! output and formatted strings" do
    value = SignatureLayoutValue.new("def call(first : Int32, second : String)")
    output = IO::Memory.new
    previous_output = AwesomePrint.output

    begin
      AwesomePrint.output = output
      ap!(value, width: 30, colors_enabled: false).should eq(value)

      output.to_s.should end_with("\n#{AwesomePrint.format(value, width: 30)}\n")
      output.to_s.should contain("def call(\n")
    ensure
      AwesomePrint.output = previous_output
    end
  end
end
