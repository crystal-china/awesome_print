module AwesomePrint
  # Builds text with optional line breaks using the current inspector's width and indentation.
  def self.layout(inspector : Inspector, &) : String
    layout = Layout.new(inspector)
    yield layout
    layout.to_s
  end

  # A group stays on one line when it fits; otherwise its breakable separators become newlines.
  class Layout
    private record Text, value : String, width : Int32?
    private record Break, separator : String, indentation : Int32 do
      def width : Int32
        separator.size
      end
    end

    private class Group
      getter parts = [] of (Text | Break | Group)
      getter width : Int32? = 0

      def add(part : Text | Break | Group) : Nil
        @parts << part
        @width = if (width = @width) && (part_width = part.width)
                   width + part_width
                 end
      end
    end

    def initialize(@inspector : Inspector)
      @root = Group.new
      @group = @root
      @indentation = @inspector.current_indentation
    end

    def text(value : String) : Nil
      width = visible_size(value) unless value.includes?('\n')
      @group.add(Text.new(value, width))
    end

    def breakable(separator : String = " ") : Nil
      @group.add(Break.new(separator, @indentation))
    end

    def group(&) : Nil
      parent = @group
      @group = Group.new
      begin
        yield
      ensure
        child = @group
        @group = parent
        parent.add(child)
      end
    end

    def nest(amount : Int32 = @inspector.indent_size.abs, &) : Nil
      @indentation += amount
      yield
    ensure
      @indentation -= amount
    end

    def to_s(io : IO) : Nil
      write_group(io, @root, @inspector.current_column)
    end

    private def write_group(io : IO, group : Group, column : Int32, flat : Bool = false, trailing_width : Int32 = 0) : Int32
      width = @inspector.width
      if width && @inspector.multiline
        flat ||= (size = group.width) ? column + size + trailing_width <= width : false
      else
        flat = true
      end

      group.parts.each_with_index do |part, index|
        case part
        when Text
          io << part.value
          if size = part.width
            column += size
          else
            column = visible_size(part.value.rpartition('\n')[2])
          end
        when Break
          if flat
            io << part.separator
            column += part.width
          else
            io << '\n' << " " * part.indentation
            column = part.indentation
          end
        when Group
          if flat
            column = write_group(io, part, column, true)
          else
            following_width, complete = prefix_width(group.parts, index + 1)
            following_width += trailing_width if complete
            column = write_group(io, part, column, false, following_width)
          end
        end
      end
      column
    end

    # Reserve following text up to the next possible or literal line break.
    private def prefix_width(parts : Array(Text | Break | Group), start : Int32 = 0) : {Int32, Bool}
      width = 0
      (start...parts.size).each do |index|
        case part = parts[index]
        when Text
          if size = part.width
            width += size
          else
            return {width + visible_size(part.value.partition('\n')[0]), false}
          end
        when Break
          return {width, false}
        when Group
          size, complete = prefix_width(part.parts)
          width += size
          return {width, false} unless complete
        end
      end
      {width, true}
    end

    private def visible_size(text : String) : Int32
      text.gsub(/\e\[[\d;]*m/, "").size
    end
  end
end
