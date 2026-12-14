require "./spec_helper"

private class RecursivePersonForAwesomePrint
  property friend : RecursivePersonForAwesomePrint?

  def initialize(@name : String)
  end
end

private class RecursiveKeyForAwesomePrint
  property mapping : Hash(RecursiveKeyForAwesomePrint, Int32)?
end

private alias RecursiveArrayValueForAwesomePrint = String | Array(RecursiveArrayValueForAwesomePrint)
private alias RecursiveHashValueForAwesomePrint = Int32 | Hash(Symbol, RecursiveHashValueForAwesomePrint)

describe AwesomePrint::Inspector do
  it "replaces recursive object references with a placeholder" do
    person = RecursivePersonForAwesomePrint.new("Diana")
    person.friend = person

    output = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false).awesome(person)

    output.should contain("@name = \"Diana\"")
    output.should contain("@friend = ...RecursivePersonForAwesomePrint...")
  end

  it "puts non-recursive fields before recursive fields" do
    person = RecursivePersonForAwesomePrint.new("Diana")
    person.friend = person

    output = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false).awesome(person)

    output.index("@name = \"Diana\"").not_nil!.should be < output.index("@friend = ...RecursivePersonForAwesomePrint...").not_nil!
  end

  it "keeps recursive fields after non-recursive fields when order is sorted" do
    person = RecursivePersonForAwesomePrint.new("Diana")
    person.friend = person

    output = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false, order: :sorted).awesome(person)

    output.index("@name = \"Diana\"").not_nil!.should be < output.index("@friend = ...RecursivePersonForAwesomePrint...").not_nil!
  end

  it "shows only field names when recursive fields are omitted" do
    person = RecursivePersonForAwesomePrint.new("Diana")
    person.friend = person

    output = AwesomePrint.format(person, indent_size: 2, object_id: false, limit: 1)

    output.should eq("#<RecursivePersonForAwesomePrint {\n  @name .. @friend\n}>")
  end

  it "replaces recursive arrays with an array placeholder" do
    values = [] of RecursiveArrayValueForAwesomePrint
    values << "one"
    values << values

    output = AwesomePrint::Inspector.new(indent_size: 2, colors_enabled: false).awesome(values)

    output.should contain("[0] \"one\"")
    output.should contain("[1] [...]")
  end

  it "formats recursive hash value aliases in string and streamed output" do
    values = {} of Symbol => RecursiveHashValueForAwesomePrint
    values[:value] = 1
    values[:self] = values
    inspector = AwesomePrint::Inspector.new(colors_enabled: false, indent_size: 2)

    output = inspector.awesome(values)
    output.should contain("value: 1")
    output.should contain("self: {...}")
    io = IO::Memory.new
    inspector.write_awesome(io, values)
    io.to_s.should eq(output)
  end

  it "shares circular reference tracking when formatting object keys" do
    key = RecursiveKeyForAwesomePrint.new
    values = {key => 1}
    key.mapping = values
    inspector = AwesomePrint::Inspector.new(colors_enabled: false, object_id: false)

    output = inspector.awesome(values)
    output.should contain("@mapping = {...}")
    output.should start_with("{\n")
    output.should end_with("\n}")
    inspector.multiline.should be_true
    io = IO::Memory.new
    inspector.write_awesome(io, values)
    io.to_s.should eq(output)
  end

  it "formats named tuple fields declared with recursive value aliases" do
    value = "one".as(RecursiveArrayValueForAwesomePrint)
    output = AwesomePrint.format({node: value}, multiline: false, order: :sorted)

    output.should eq(%({ node: "one" }))
  end
end
