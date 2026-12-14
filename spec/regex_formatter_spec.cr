require "./spec_helper"

private def strip_ansi(value : String) : String
  value.gsub(/\e\[[\d;]+m/, "")
end

describe AwesomePrint::Formatters::RegexFormatter do
  it "formats regex literals" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: false)
    output = AwesomePrint::Formatters::RegexFormatter.new(/foo/, inspector).format

    output.should eq("/foo/")
  end

  it "formats regexes with options" do
    inspector = AwesomePrint::Inspector.new(colors_enabled: false)
    output = AwesomePrint::Formatters::RegexFormatter.new(/foo/i, inspector).format

    output.should eq("/foo/i")
  end

  it "keeps regex text stable when colors are enabled" do
    inspector = AwesomePrint::Inspector.new
    output = AwesomePrint::Formatters::RegexFormatter.new(/foo/, inspector).format

    strip_ansi(output).should eq("/foo/")
  end

  it "preserves escaped slashes and literal option suffixes" do
    value = Regex.new("a/b", Regex::Options::IGNORE_CASE)

    AwesomePrint.format(value).should eq(value.inspect)
    colored = AwesomePrint.format(value, colors_enabled: true)
    strip_ansi(colored).should eq(value.inspect)
    colored.should contain(AwesomePrint::Colors.string("a\\/b"))
    colored.should contain(AwesomePrint::Colors.symbol("i"))
  end

  it "preserves options that cannot be represented as regex literal suffixes" do
    value = Regex.new("foo", Regex::Options::ANCHORED)

    AwesomePrint.format(value).should eq(value.inspect)
    strip_ansi(AwesomePrint.format(value, colors_enabled: true)).should eq(value.inspect)
  end
end
