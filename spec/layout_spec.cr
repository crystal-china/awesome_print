require "./spec_helper"

private def layout_call(inspector : AwesomePrint::Inspector) : String
  AwesomePrint.layout(inspector) do |layout|
    layout.group do
      layout.text(AwesomePrint::Colors.symbol("call", inspector.colorize?))
      layout.text("(")
      layout.nest do
        layout.breakable("")
        layout.text("alpha,")
        layout.breakable
        layout.text("beta")
      end
      layout.breakable("")
      layout.text(")")
    end
  end
end

describe "Width layout" do
  it "keeps fitting groups inline and breaks wider groups" do
    layout_call(AwesomePrint::Inspector.new(colors_enabled: false)).should eq("call(alpha, beta)")
    layout_call(AwesomePrint::Inspector.new(colors_enabled: false, width: 12, indent_size: 2)).should eq("call(\n  alpha,\n  beta\n)")
  end

  it "ignores ANSI colors when measuring the available width" do
    {17, 16}.each do |width|
      plain = layout_call(AwesomePrint::Inspector.new(colors_enabled: false, width: width))
      colored = layout_call(AwesomePrint::Inspector.new(colors_enabled: true, width: width))

      colored.gsub(/\e\[[\d;]*m/, "").should eq(plain)
    end
  end

  it "lets nested groups stay inline after their outer group breaks" do
    inspector = AwesomePrint::Inspector.new(width: 17, indent_size: 2)
    output = AwesomePrint.layout(inspector) do |layout|
      layout.group do
        layout.text("outer(")
        layout.nest do
          layout.breakable("")
          layout.group do
            layout.text("inner(alpha,")
            layout.breakable
            layout.text("b)")
          end
        end
        layout.breakable("")
        layout.text(")")
      end
    end

    output.should eq("outer(\n  inner(alpha, b)\n)")
  end

  it "keeps groups inline when width is nil or multiline is false" do
    layout_call(AwesomePrint::Inspector.new(width: nil, colors_enabled: false)).should eq("call(alpha, beta)")
    layout_call(AwesomePrint::Inspector.new(width: 1, multiline: false, colors_enabled: false)).should eq("call(alpha, beta)")
  end

  it "reserves enclosing suffixes when deciding whether nested groups fit" do
    inspector = AwesomePrint::Inspector.new(width: 15)
    output = AwesomePrint.layout(inspector) do |layout|
      layout.text("call(")
      layout.group do
        layout.group do
          layout.text("a,")
          layout.breakable
          layout.text("b")
        end
        layout.text(")")
      end
      layout.text(" : Nil")
    end

    output.should eq("call(a,\nb) : Nil")
  end

  it "uses configured width and accepts per-call overrides" do
    previous_width = AwesomePrint.settings.width
    begin
      AwesomePrint.configure { |settings| settings.width = 12 }
      layout_call(AwesomePrint::Inspector.from_defaults(colors_enabled: false)).should contain('\n')
      layout_call(AwesomePrint::Inspector.from_defaults(width: nil, colors_enabled: false)).should eq("call(alpha, beta)")
    ensure
      AwesomePrint.settings.width = previous_width
    end
  end

  it "rejects nonpositive widths" do
    {0, -1}.each do |width|
      expect_raises(ArgumentError, "Invalid width: #{width}. Expected a positive integer or nil.") do
        AwesomePrint.format(1, width: width)
      end
    end
  end
end
