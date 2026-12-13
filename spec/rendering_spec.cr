require "./spec_helper"

private class RenderingProbe
  class_property calls : Int32 = 0

  def inspect(io : IO)
    self.class.calls += 1
    io << "probe"
  end
end

private class OmittedRenderingProbe
  def inspect(io : IO)
    raise "omitted value was inspected"
  end
end

private alias RenderingValue = RenderingProbe | OmittedRenderingProbe

private def rendering_probes
  {RenderingProbe.new, RenderingProbe.new, RenderingProbe.new, RenderingProbe.new, RenderingProbe.new}
end

private struct StructRenderingProbe
  def initialize(@e : RenderingValue, @d : RenderingValue, @c : RenderingValue, @b : RenderingValue, @a : RenderingValue)
  end
end

private class ObjectRenderingProbe
  def initialize(@e : RenderingValue, @d : RenderingValue, @c : RenderingValue, @b : RenderingValue, @a : RenderingValue)
  end
end

private class WideObjectRenderingProbe < ObjectRenderingProbe
  def initialize(
    @i : RenderingProbe = RenderingProbe.new,
    @h : RenderingProbe = RenderingProbe.new,
    @g : RenderingProbe = RenderingProbe.new,
    @f : RenderingProbe = RenderingProbe.new,
  )
    super(*rendering_probes)
  end
end

private struct CustomInspectRenderingProbe
  class_property calls : Int32 = 0

  def initialize(@name : String = "call")
  end

  def inspect(io : IO)
    self.class.calls += 1
    io << "def " << @name << "()"
  end
end

private module ModuleRenderingInspect
  def inspect(io : IO)
    io << "ModuleInspectRenderingProbe(custom)"
  end
end

private struct ModuleInspectRenderingProbe
  include ModuleRenderingInspect

  def initialize(@name : String = "call")
  end
end

describe "Value rendering" do
  before_each do
    RenderingProbe.calls = 0
    CustomInspectRenderingProbe.calls = 0
  end

  it "calls a custom struct inspect once" do
    AwesomePrint.format(CustomInspectRenderingProbe.new).should eq("def call()")

    CustomInspectRenderingProbe.calls.should eq(1)
  end

  it "recognizes custom inspect from a module without relying on its text" do
    AwesomePrint.format(ModuleInspectRenderingProbe.new).should eq("ModuleInspectRenderingProbe(custom)")
  end

  [false, true].each do |multiline|
    [false, true].each do |raw|
      it "renders each struct field once with multiline: #{multiline}, raw: #{raw}" do
        value = StructRenderingProbe.new(*rendering_probes)

        AwesomePrint.format(value, multiline: multiline, raw: raw)

        RenderingProbe.calls.should eq(5)
      end

      it "skips omitted struct values with multiline: #{multiline}, raw: #{raw}" do
        value = StructRenderingProbe.new(RenderingProbe.new, OmittedRenderingProbe.new, OmittedRenderingProbe.new, OmittedRenderingProbe.new, RenderingProbe.new)

        [:natural, :sorted].each do |order|
          RenderingProbe.calls = 0
          output = AwesomePrint.format(value, multiline: multiline, raw: raw, order: order, limit: 3)

          RenderingProbe.calls.should eq(2)
          output.should contain("@e = probe")
          output.should contain("@a = probe")
          output.should contain(multiline ? (order == :sorted ? "@b .. @d" : "@d .. @b") : "..")
        end
      end
    end

    it "renders each object field once with multiline: #{multiline}" do
      value = ObjectRenderingProbe.new(*rendering_probes)

      AwesomePrint.format(value, multiline: multiline)

      RenderingProbe.calls.should eq(5)
    end

    it "skips omitted object values with multiline: #{multiline}" do
      value = ObjectRenderingProbe.new(RenderingProbe.new, OmittedRenderingProbe.new, OmittedRenderingProbe.new, OmittedRenderingProbe.new, RenderingProbe.new)

      [:natural, :sorted].each do |order|
        RenderingProbe.calls = 0
        output = AwesomePrint.format(value, multiline: multiline, order: order, limit: 3)

        RenderingProbe.calls.should eq(2)
        output.should contain("@e = probe")
        output.should contain("@a = probe")
        output.should contain(multiline ? (order == :sorted ? "@b .. @d" : "@d .. @b") : "..")
      end
    end

    it "skips omitted hash values with multiline: #{multiline}" do
      value = {:e => RenderingProbe.new, :d => OmittedRenderingProbe.new, :c => OmittedRenderingProbe.new, :b => OmittedRenderingProbe.new, :a => RenderingProbe.new}

      [:natural, :sorted].each do |order|
        RenderingProbe.calls = 0
        output = AwesomePrint.format(value, multiline: multiline, order: order, limit: 3)

        RenderingProbe.calls.should eq(2)
        output.should contain("e: probe")
        output.should contain("a: probe")
        output.should contain(multiline ? (order == :sorted ? "b: .. d:" : "d: .. b:") : "..")
      end
    end

    it "skips omitted named tuple values with multiline: #{multiline}" do
      value = {e: RenderingProbe.new, d: OmittedRenderingProbe.new, c: OmittedRenderingProbe.new, b: OmittedRenderingProbe.new, a: RenderingProbe.new}

      [:natural, :sorted].each do |order|
        RenderingProbe.calls = 0
        output = AwesomePrint.format(value, multiline: multiline, order: order, limit: 3)

        RenderingProbe.calls.should eq(2)
        output.should contain("e: probe")
        output.should contain("a: probe")
        output.should contain(multiline ? (order == :sorted ? "b: .. d:" : "d: .. b:") : "..")
      end
    end

    it "skips omitted set elements in string and streamed output with multiline: #{multiline}" do
      value = Set{RenderingProbe.new, OmittedRenderingProbe.new, OmittedRenderingProbe.new, OmittedRenderingProbe.new, RenderingProbe.new}
      inspector = AwesomePrint::Inspector.new(multiline: multiline, colors_enabled: false, limit: 3)
      output = inspector.awesome(value)

      RenderingProbe.calls.should eq(2)
      output.should contain("..")

      RenderingProbe.calls = 0
      io = IO::Memory.new
      inspector.write_awesome(io, value)

      RenderingProbe.calls.should eq(2)
      io.to_s.should eq(output)
    end

    it "does not render values when a limit of one omits all entries with multiline: #{multiline}" do
      values = {
        StructRenderingProbe.new(*rendering_probes),
        ObjectRenderingProbe.new(*rendering_probes),
        {:a => RenderingProbe.new, :b => RenderingProbe.new},
        {a: RenderingProbe.new, b: RenderingProbe.new},
        Set{RenderingProbe.new, RenderingProbe.new},
      }

      values.each do |value|
        RenderingProbe.calls = 0
        output = AwesomePrint.format(value, multiline: multiline, limit: 1)

        output.should contain("..")
        RenderingProbe.calls.should eq(0)
      end
    end
  end

  it "renders each hash key once when aligning and sorting entries" do
    value = {RenderingProbe.new => 1, RenderingProbe.new => 2, RenderingProbe.new => 3}

    AwesomePrint.format(value, order: :sorted)

    RenderingProbe.calls.should eq(3)
  end

  it "shows all entries in single line output when no limit is set" do
    values = {
      WideObjectRenderingProbe.new,
      (1..9).to_h { |index| {index, RenderingProbe.new} },
      {a: RenderingProbe.new, b: RenderingProbe.new, c: RenderingProbe.new, d: RenderingProbe.new, e: RenderingProbe.new, f: RenderingProbe.new, g: RenderingProbe.new, h: RenderingProbe.new, i: RenderingProbe.new},
      Set.new(Array.new(9) { RenderingProbe.new }),
    }

    values.each do |value|
      RenderingProbe.calls = 0
      output = AwesomePrint.format(value, multiline: false)

      output.scan(/probe/).size.should eq(9)
      output.should_not contain("..")
      RenderingProbe.calls.should eq(9)
    end
  end

  it "does not retain rendered values between formatter calls" do
    value = ObjectRenderingProbe.new(*rendering_probes)
    formatter = AwesomePrint::Formatters::ObjectFormatter.new(value, AwesomePrint::Inspector.new(colors_enabled: false))

    first = formatter.format
    second = formatter.format

    second.should eq(first)
    RenderingProbe.calls.should eq(10)
  end
end
