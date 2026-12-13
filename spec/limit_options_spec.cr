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

private def strip_ansi(value : String) : String
  value.gsub(/\e\[[\d;]+m/, "")
end

describe "Index and limit options" do
  sequences_for_limit_options.each do |name, value, opening, closing|
    [false, true].each do |colors_enabled|
      it "hides omitted #{name} indices in string and streamed output with colors_enabled: #{colors_enabled}" do
        inspector = AwesomePrint::Inspector.new(index: false, limit: 3, indent_size: 2, colors_enabled: colors_enabled)
        output = inspector.awesome(value)

        strip_ansi(output).should eq("#{opening}\n  1,\n  ..,\n  5\n#{closing}")

        io = IO::Memory.new
        inspector.write_awesome(io, value)
        io.to_s.should eq(output)
      end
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

  [0, -1, Int32::MIN].each do |limit|
    it "rejects limit #{limit} at inspector construction" do
      expect_raises(ArgumentError, "Invalid limit: #{limit}. Expected a positive integer or nil.") do
        AwesomePrint::Inspector.new(limit: limit)
      end
    end

    it "rejects limit #{limit} even for scalars and empty containers" do
      {42, [] of Int32}.each do |value|
        expect_raises(ArgumentError, "Invalid limit: #{limit}. Expected a positive integer or nil.") do
          AwesomePrint.format(value, limit: limit)
        end
      end
    end

    it "rejects limit #{limit} before ap! writes output" do
      output = IO::Memory.new
      previous_output = AwesomePrint.output

      begin
        AwesomePrint.output = output
        expect_raises(ArgumentError, "Invalid limit: #{limit}. Expected a positive integer or nil.") do
          ap!([1, 2, 3], limit: limit)
        end

        output.to_s.should eq("")
      ensure
        AwesomePrint.output = previous_output
      end
    end

    it "validates configured limit #{limit} while allowing per-call overrides" do
      previous_limit = AwesomePrint.settings.limit

      begin
        AwesomePrint.configure { |settings| settings.limit = limit }

        expect_raises(ArgumentError, "Invalid limit: #{limit}. Expected a positive integer or nil.") do
          AwesomePrint::Inspector.from_defaults
        end

        expect_raises(ArgumentError, "Invalid limit: #{limit}. Expected a positive integer or nil.") do
          AwesomePrint.format([1, 2, 3])
        end

        AwesomePrint.format([1, 2, 3], limit: nil, multiline: false).should eq("[ 1, 2, 3 ]")
        AwesomePrint.format([1, 2, 3], limit: 1, multiline: false).should eq("[ .. ]")
      ensure
        AwesomePrint.settings.limit = previous_limit
      end
    end
  end

  it "accepts nil and the positive limit boundaries" do
    AwesomePrint::Inspector.new(limit: nil).limit.should be_nil
    AwesomePrint.format([1, 2, 3], limit: 1, multiline: false).should eq("[ .. ]")
    AwesomePrint.format([1, 2, 3], limit: Int32::MAX, multiline: false).should eq("[ 1, 2, 3 ]")
  end
end
