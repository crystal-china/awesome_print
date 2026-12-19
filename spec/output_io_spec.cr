require "./spec_helper"

describe "Per-call output IO" do
  it "prints each expression to the given IO and preserves the global output" do
    output = IO::Memory.new
    previous_output = AwesomePrint.output

    ap!(1, "two", io: output, file: "io_spec.cr", line: 12).should eq({1, "two"})

    output.to_s.should eq("io_spec.cr:12  1  (Int32)\n1\nio_spec.cr:12  \"two\"  (String)\n\"two\"\n")
    AwesomePrint.output.should be(previous_output)
  end

  it "evaluates the IO and value expressions once for multiple arguments" do
    output = IO::Memory.new
    calls = 0
    destination = -> do
      calls += 1
      output
    end
    values = [1, 2]

    ap!(values.shift, values.shift, io: destination.call, colors_enabled: false).should eq({1, 2})

    calls.should eq(1)
    values.should be_empty
    output.to_s.should contain("\n1\n")
    output.to_s.should end_with("\n2\n")
  end

  it "still defaults to the configured global output" do
    output = IO::Memory.new
    previous_output = AwesomePrint.output
    begin
      AwesomePrint.output = output
      ap!(7, colors_enabled: false).should eq(7)

      output.to_s.should end_with("\n7\n")

      inspector = AwesomePrint::Inspector.new(colors_enabled: false)
      AwesomePrint.print(expression: "value", value: 8, file: "io_spec.cr", line: 12, inspector: inspector)
      output.to_s.should end_with("\n8\n")
    ensure
      AwesomePrint.output = previous_output
    end
  end

  it "accepts the same destination in AwesomePrint.print" do
    output = IO::Memory.new

    AwesomePrint.print(expression: "value", value: 7, file: "io_spec.cr", line: 12, io: output)

    output.to_s.should eq("io_spec.cr:12  value  (Int32)\n7\n")
  end
end
