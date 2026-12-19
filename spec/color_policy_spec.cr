require "./spec_helper"

private class TerminalOutputForAwesomePrint < IO::Memory
  def tty? : Bool
    true
  end
end

private def with_color_output(output : IO::Memory, no_color : String? = nil, &)
  previous_output = AwesomePrint.output
  previous_colors = AwesomePrint.settings.colors_enabled
  previous_no_color = ENV["NO_COLOR"]?
  previous_term = ENV["TERM"]?
  begin
    AwesomePrint.output = output
    AwesomePrint.settings.colors_enabled = nil
    ENV["NO_COLOR"] = no_color
    ENV["TERM"] = "xterm"
    yield
  ensure
    AwesomePrint.output = previous_output
    AwesomePrint.settings.colors_enabled = previous_colors
    ENV["NO_COLOR"] = previous_no_color
    ENV["TERM"] = previous_term
  end
end

describe "Default color policy" do
  it "detects colors from the per-call IO rather than the global output" do
    terminal = TerminalOutputForAwesomePrint.new
    redirected = IO::Memory.new

    with_color_output(terminal) do
      ap!(1, io: redirected)
      redirected.to_s.should_not contain("\e[")
      terminal.to_s.should eq("")
    end

    redirected.clear
    with_color_output(redirected) do
      ap!(1, io: terminal)
      terminal.to_s.should contain(AwesomePrint::Colors.number("1"))
      redirected.to_s.should eq("")

      terminal.clear
      ENV["NO_COLOR"] = "1"
      ap!(1, io: terminal)
      terminal.to_s.should_not contain("\e[")
    end
  end

  it "uses plain text when ap! output is redirected" do
    output = IO::Memory.new
    with_color_output(output) do
      ap!(1)

      output.to_s.should_not contain("\e[")
    end
  end

  it "keeps colors for terminal output when NO_COLOR is empty" do
    output = TerminalOutputForAwesomePrint.new
    with_color_output(output, no_color: "") do
      ap!(1)

      output.to_s.should contain(AwesomePrint::Colors.number("1"))
    end
  end

  it "honors NO_COLOR on a terminal" do
    output = TerminalOutputForAwesomePrint.new
    with_color_output(output, no_color: "1") do
      ap!(1)

      output.to_s.should_not contain("\e[")
    end
  end

  it "disables automatic colors for a dumb terminal" do
    output = TerminalOutputForAwesomePrint.new
    with_color_output(output) do
      ENV["TERM"] = "dumb"
      ap!(1)

      output.to_s.should_not contain("\e[")
    end
  end

  it "lets explicit options override configuration and environment" do
    output = IO::Memory.new
    with_color_output(output, no_color: "1") do
      AwesomePrint.settings.colors_enabled = false
      ap!(1, colors_enabled: true)

      output.to_s.should contain(AwesomePrint::Colors.number("1"))
    end
  end

  it "lets configured colors override the environment and explicit options disable them" do
    output = IO::Memory.new
    with_color_output(output, no_color: "1") do
      AwesomePrint.settings.colors_enabled = true
      ap!(1)
      output.to_s.should contain(AwesomePrint::Colors.number("1"))

      output.clear
      ap!(1, colors_enabled: false)
      output.to_s.should_not contain("\e[")
    end
  end

  it "keeps format plain by default even when the output is a terminal" do
    with_color_output(TerminalOutputForAwesomePrint.new) do
      AwesomePrint.format(1).should eq("1")
    end
  end
end
