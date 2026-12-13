require "./spec_helper"

private def sequences_for_limit_options
  {
    {"Array", [1, 2, 3, 4, 5], "[", "]"},
    {"Tuple", {1, 2, 3, 4, 5}, "{", "}"},
    {"Slice", Slice[1, 2, 3, 4, 5], "Slice[", "]"},
    {"Bytes", Bytes[1, 2, 3, 4, 5], "Bytes[", "]"},
    {"StaticArray", StaticArray[1, 2, 3, 4, 5], "StaticArray[", "]"},
  }
end

describe "Index and limit options" do
  sequences_for_limit_options.each do |name, value, opening, closing|
    it "hides omitted #{name} indices in string and streamed output" do
      inspector = AwesomePrint::Inspector.new(index: false, limit: 3, indent_size: 2, colors_enabled: false)
      output = inspector.awesome(value)

      output.should eq("#{opening}\n  1,\n  ..,\n  5\n#{closing}")

      io = IO::Memory.new
      inspector.write_awesome(io, value)
      io.to_s.should eq(output)
    end
  end

  it "hides indices when the entire array is omitted" do
    output = AwesomePrint.format([1, 2, 3], index: false, limit: 1, indent_size: 2)

    output.should eq("[\n  ..\n]")
  end

  it "preserves nested omission indentation when indices are hidden" do
    output = AwesomePrint.format([[1, 2, 3, 4, 5]], index: false, limit: 3, indent_size: 2)

    output.should eq("[\n  [\n    1,\n    ..,\n    5\n  ]\n]")
  end

  it "passes index: false to the omission line through ap!" do
    output = IO::Memory.new
    previous_output = AwesomePrint.output

    begin
      AwesomePrint.output = output
      ap!([1, 2, 3, 4, 5], index: false, limit: 3, indent_size: 2, colors_enabled: false)

      output.to_s.should end_with("[\n  1,\n  ..,\n  5\n]\n")
    ensure
      AwesomePrint.output = previous_output
    end
  end

  it "rejects zero and negative limits at inspector construction" do
    [0, -1].each do |limit|
      expect_raises(ArgumentError, "Invalid limit: #{limit}. Expected a positive integer or nil.") do
        AwesomePrint::Inspector.new(limit: limit)
      end
    end
  end

  it "validates limits before formatting an empty container" do
    expect_raises(ArgumentError, "Invalid limit: 0. Expected a positive integer or nil.") do
      AwesomePrint.format([] of Int32, limit: 0)
    end
  end

  it "rejects invalid limits before ap! writes output" do
    output = IO::Memory.new
    previous_output = AwesomePrint.output

    begin
      AwesomePrint.output = output
      expect_raises(ArgumentError, "Invalid limit: -1. Expected a positive integer or nil.") do
        ap!([1, 2, 3], limit: -1)
      end

      output.to_s.should eq("")
    ensure
      AwesomePrint.output = previous_output
    end
  end

  it "validates limits from global configuration" do
    previous_limit = AwesomePrint.settings.limit

    begin
      AwesomePrint.configure { |settings| settings.limit = 0 }

      expect_raises(ArgumentError, "Invalid limit: 0. Expected a positive integer or nil.") do
        AwesomePrint.format(42)
      end
    ensure
      AwesomePrint.settings.limit = previous_limit
    end
  end
end
