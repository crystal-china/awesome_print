require "./spec_helper"

private enum DemoEnumForAwesomePrint
  Alpha
  Beta
end

private enum OtherEnumForAwesomePrint
  Gamma
end

private def strip_ansi(value : String) : String
  value.gsub(/\e\[[\d;]+m/, "")
end

describe AwesomePrint::Formatters::EnumFormatter do
  it "formats enums using Crystal enum syntax" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: false)
    output = AwesomePrint::Formatters::EnumFormatter.new(DemoEnumForAwesomePrint::Alpha, inspector).format

    output.should eq("DemoEnumForAwesomePrint::Alpha")
  end

  it "keeps enum text stable when colors are enabled" do
    inspector = AwesomePrint::Inspector.new
    output = AwesomePrint::Formatters::EnumFormatter.new(DemoEnumForAwesomePrint::Alpha, inspector).format

    strip_ansi(output).should eq("DemoEnumForAwesomePrint::Alpha")
  end

  it "colors enum class, separator, and value separately" do
    inspector = AwesomePrint::Inspector.new
    output = AwesomePrint::Formatters::EnumFormatter.new(DemoEnumForAwesomePrint::Alpha, inspector).format

    output.should contain(AwesomePrint::Colors.class("DemoEnumForAwesomePrint"))
    output.should contain(AwesomePrint::Colors.hash("::"))
    output.should contain(AwesomePrint::Colors.symbol("Alpha"))
  end

  it "uses each enum's actual type when formatting a union" do
    values = [DemoEnumForAwesomePrint::Alpha, OtherEnumForAwesomePrint::Gamma]
    expected = ["DemoEnumForAwesomePrint::Alpha", "OtherEnumForAwesomePrint::Gamma"]

    values.each_with_index do |value, index|
      AwesomePrint.format(value).should eq(expected[index])
      colored = AwesomePrint.format(value, colors_enabled: true)
      strip_ansi(colored).should eq(expected[index])
    end
  end
end
