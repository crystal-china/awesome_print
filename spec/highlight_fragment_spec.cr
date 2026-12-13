require "./spec_helper"

describe "AwesomePrint.highlight_fragment" do
  it "colors a type expression without a method signature" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: true)
    output = AwesomePrint.highlight_fragment("Array(Int32 | Nil)", inspector)

    output.should eq(
      AwesomePrint::Colors.class("Array") +
      AwesomePrint::Colors.hash("(") +
      AwesomePrint::Colors.class("Int32") + " " +
      AwesomePrint::Colors.hash("|") + " " +
      AwesomePrint::Colors.class("Nil") +
      AwesomePrint::Colors.hash(")")
    )
  end

  it "preserves source whitespace and quoted literals while adding colors" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: true)
    source = %([\t:ready, "a\\"b", true, false, nil, 12,\n ':' ])
    output = AwesomePrint.highlight_fragment(source, inspector)

    output.should contain(AwesomePrint::Colors.symbol(":ready"))
    output.should contain(AwesomePrint::Colors.string(%("a\\"b")))
    output.should contain(AwesomePrint::Colors.string("':'"))
    output.gsub(/\e\[[\d;]*m/, "").should eq(source)
  end

  it "returns the original source when colors are disabled" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: false)
    source = %(\tArray(Int32 | Nil)\n[:ready, "quoted", false])

    AwesomePrint.highlight_fragment(source, inspector).should eq(source)
  end

  it "leaves raw handling and layout options to the caller" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: true, raw: true, limit: 1, indent_size: 8)

    inspector.increase_indentation do
      AwesomePrint.highlight_fragment(":ready", inspector).should eq(AwesomePrint::Colors.symbol(":ready"))
      inspector.current_indentation.should eq(8)
    end
  end
end
