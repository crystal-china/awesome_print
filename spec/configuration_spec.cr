require "./spec_helper"

private class ConfigPersonForAwesomePrint
  def initialize(@name : String, @rank : Int32)
  end
end

private def reset_awesome_print_settings
  AwesomePrint.configure do |settings|
    settings.indent_size = 4
    settings.multiline = true
    settings.width = 80
    settings.index = true
    settings.limit = nil
    settings.raw = false
    settings.colors_enabled = nil
    settings.show_backtrace = true
    settings.backtrace_limit = 8
    settings.object_id = true
    settings.max_path_length = 42
    settings.order = :natural
    settings.hash_format = :symbol
  end
end

private def strip_ansi(value : String) : String
  value.gsub(/\e\[[\d;]+m/, "")
end

describe "AwesomePrint.configure" do
  it "rejects unknown options instead of ignoring misspelled names" do
    expect_raises(ArgumentError, "Unknown option: limti") do
      AwesomePrint.format([1, 2, 3], limti: 1)
    end
  end

  it "rejects unknown ap! options before writing output" do
    io = IO::Memory.new
    previous_output = AwesomePrint.output
    begin
      AwesomePrint.output = io
      expect_raises(ArgumentError, "Unknown option: color_enabled") do
        ap!(1, color_enabled: false)
      end
      io.to_s.should eq("")
    ensure
      AwesomePrint.output = previous_output
    end
  end

  it "applies configured defaults to ap!" do
    reset_awesome_print_settings

    begin
      AwesomePrint.configure do |settings|
        settings.limit = 5
        settings.object_id = false
      end

      io = IO::Memory.new
      AwesomePrint.output = io
      person = ConfigPersonForAwesomePrint.new("Diana", 1)

      ap!([1, 2, 3, 4, 5, 6, 7])
      ap!(person)

      output = strip_ansi(io.to_s)
      output.should contain("[2] .. [4]")
      output.should contain("#<ConfigPersonForAwesomePrint {")
      output.should_not contain(":0x")
    ensure
      reset_awesome_print_settings
    end
  end

  it "lets per-call options override configured defaults" do
    reset_awesome_print_settings

    begin
      AwesomePrint.configure do |settings|
        settings.multiline = false
        settings.order = :sorted
        settings.limit = 1
      end

      output = AwesomePrint.format({"z" => 1, "a" => 2}, multiline: true, order: :natural, limit: nil)

      output.should eq <<-TEXT
{
    "z" => 1,
    "a" => 2
}
TEXT
    ensure
      reset_awesome_print_settings
    end
  end

  it "allows configured colors while still accepting an explicit plain format call" do
    reset_awesome_print_settings

    begin
      AwesomePrint.configure do |settings|
        settings.colors_enabled = true
      end

      colored = AwesomePrint.format([1, 2, 3], multiline: false)
      plain = AwesomePrint.format([1, 2, 3], multiline: false, colors_enabled: false)

      colored.should_not eq("[ 1, 2, 3 ]")
      strip_ansi(colored).should eq("[ 1, 2, 3 ]")
      plain.should eq("[ 1, 2, 3 ]")
    ensure
      reset_awesome_print_settings
    end
  end

  it "shortens long ap! header paths with max_path_length" do
    reset_awesome_print_settings

    begin
      AwesomePrint.configure do |settings|
        settings.max_path_length = 26
      end

      io = IO::Memory.new
      AwesomePrint.output = io
      inspector = AwesomePrint::Inspector.from_defaults(colors_enabled: false)

      AwesomePrint.print(
        expression: "value",
        value: 1,
        file: "#{Dir.current}/spec/fixtures/deeply/nested/example.cr",
        line: 12,
        inspector: inspector
      )

      io.to_s.should contain("…/deeply/nested/example.cr:12  value  (Int32)")
    ensure
      reset_awesome_print_settings
    end
  end

  it "shows only an ellipsis when the maximum header path length is one" do
    io = IO::Memory.new
    previous_output = AwesomePrint.output

    begin
      AwesomePrint.output = io
      ap!(1, file: "example.cr", line: 12, max_path_length: 1, colors_enabled: false)

      io.to_s.should eq("…:12  1  (Int32)\n1\n")
    ensure
      AwesomePrint.output = previous_output
    end
  end

  it "keeps short ap! header paths unchanged" do
    io = IO::Memory.new
    AwesomePrint.output = io
    inspector = AwesomePrint::Inspector.new(colors_enabled: false)

    AwesomePrint.print(
      expression: "value",
      value: 1,
      file: "#{Dir.current}/example.cr",
      line: 12,
      inspector: inspector
    )

    io.to_s.should contain("example.cr:12  value  (Int32)")
  end
end
