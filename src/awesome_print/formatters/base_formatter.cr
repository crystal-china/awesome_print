module AwesomePrint
  module Formatters
    abstract class BaseFormatter
      INDENT_CACHE = (0..100).map { |i| " " * i }

      getter inspector : Inspector

      def initialize(@inspector : Inspector)
      end

      def indentation : Int32
        inspector.current_indentation
      end

      def indented(&)
        inspector.increase_indentation { yield }
      end

      def indent(n : Int32 = indentation) : String
        if cached = INDENT_CACHE[n]?
          cached
        else
          " " * n
        end
      end

      def outdent : String
        indent((indentation - inspector.indent_size.abs).clamp(0, Int32::MAX))
      end

      def multiline_indexed_collection(items, opening_token : String, closing_token : String) : String
        data = indexed_collection_lines(items)

        "#{opening_token}\n#{data.join(",\n")}\n#{indent}#{closing_token}"
      end

      def write_multiline_indexed_collection(io : IO, items, opening_token : String, closing_token : String) : Nil
        io << opening_token << '\n'

        width = index_width(items.size)
        if partition = limited_partition(items.size)
          head, tail = partition

          head.times do |index|
            io << formatted_indexed_item(items[index], index, width)
            io << ",\n"
          end

          io << indented do
            "#{indent}#{indexed_collection_omission(head, items.size - tail - 1, width)}"
          end

          if tail.positive?
            io << ",\n"
          end

          tail.times do |offset|
            index = items.size - tail + offset
            io << formatted_indexed_item(items[index], index, width)
            io << ",\n" unless offset == tail - 1
          end
        else
          items.each_with_index do |item, index|
            io << formatted_indexed_item(item, index, width)
            io << ",\n" unless index == items.size - 1
          end
        end

        io << '\n' << indent << closing_token
      end

      def indexed_collection_lines(items) : Array(String)
        width = index_width(items.size)
        if partition = limited_partition(items.size)
          head, tail = partition
          data = Array(String).new(head + tail + 1)

          head.times do |index|
            data << formatted_indexed_item(items[index], index, width)
          end

          data << indented do
            "#{indent}#{indexed_collection_omission(head, items.size - tail - 1, width)}"
          end

          tail.times do |offset|
            index = items.size - tail + offset
            data << formatted_indexed_item(items[index], index, width)
          end

          data
        else
          # Explicitly type the result for empty NoReturn collections.
          items.map_with_index do |item, index|
            formatted_indexed_item(item, index, width).as(String)
          end.to_a
        end
      end

      def inline_collection_values(items) : Array(String)
        if partition = limited_partition(items.size)
          head, tail = partition
          data = Array(String).new(head + tail + 1)

          head.times do |index|
            data << inspector.awesome(items[index])
          end

          data << ".."

          tail.times do |offset|
            data << inspector.awesome(items[items.size - tail + offset])
          end

          data
        else
          items.map { |item| inspector.awesome(item).as(String) }.to_a
        end
      end

      def write_inline_collection(io : IO, items, opening_token : String, closing_token : String, spacing : Bool = true) : Nil
        io << opening_token
        io << ' ' if spacing

        values = inline_collection_values(items)
        values.each_with_index do |value, index|
          io << value
          io << ", " unless index == values.size - 1
        end

        io << ' ' if spacing
        io << closing_token
      end

      def indexed_collection_prefix(index : Int32, width : Int32) : String
        if inspector.index
          indent + colorize("[#{index.to_s.rjust(width)}] ", :array)
        else
          indent
        end
      end

      def index_width(size : Int32) : Int32
        (size - 1).to_s.size
      end

      private def formatted_indexed_item(item, index : Int32, width : Int32) : String
        indented do
          prefix_value(indexed_collection_prefix(index, width)) { inspector.awesome(item) }
        end
      end

      protected def prefix_value(prefix : String, &) : String
        inspector.with_column(colorless_size(prefix)) { prefix + yield }
      end

      private def indexed_collection_omission(first : Int32, last : Int32, width : Int32) : String
        return ".." unless inspector.index

        "[#{first.to_s.rjust(width)}] .. [#{last}]"
      end

      private def limited_partition(size : Int32) : {Int32, Int32}?
        limit = inspector.limit
        return unless limit
        return unless size > limit

        limited_partition_counts(limit)
      end

      private def limited_partition_counts(limit : Int32) : {Int32, Int32}
        head = limit // 2
        tail = head - ((limit - 1) % 2)
        {head, tail}
      end

      def colored_label_wrapper(label : String, opening : String = "[", closing : String = "]") : {String, String}
        {
          "#{colorize(label, :class)}#{colorize(opening, :array)}",
          colorize(closing, :array),
        }
      end

      protected def mapping_width(entries) : Int32
        visible_entries = if partition = limited_partition(entries.size)
                            head, tail = partition
                            entries.first(head) + entries.last(tail)
                          else
                            entries
                          end

        (visible_entries.max_of? { |entry| colorless_size(entry[0]) } || 0) + inspector.indent_size.abs
      end

      protected def mapping_lines(entries, &)
        lines = [] of String

        if partition = limited_partition(entries.size)
          head, tail = partition
          head.times { |index| lines << yield entries[index] }

          lines << if inspector.multiline
            indented do
              first_key = entries[head][0]
              last_key = entries[entries.size - tail - 1][0]
              "#{indent}#{first_key} .. #{last_key}"
            end
          else
            ".."
          end

          tail.times { |offset| lines << yield entries[entries.size - tail + offset] }
        else
          entries.each { |entry| lines << yield entry }
        end

        lines
      end

      protected def braced_mapping(lines : Array(String)) : String
        if inspector.multiline
          "#{colorize("{", :array)}\n#{lines.join(",\n")}\n#{indent}#{colorize("}", :array)}"
        else
          "#{colorize("{", :array)} #{lines.join(", ")} #{colorize("}", :array)}"
        end
      end

      def align(value : String, width : Int32) : String
        return value unless inspector.multiline

        effective_width = width + value.size - colorless_size(value)

        if inspector.indent_size.positive?
          "#{outdent}#{value.rjust(effective_width)}"
        elsif inspector.indent_size.zero?
          "#{indent}#{value.ljust(effective_width)}"
        else
          "#{indent(indentation + inspector.indent_size)}#{value.ljust(effective_width)}"
        end
      end

      def colorize(value : String, type : Symbol) : String
        Colors.apply(type, value, inspector.colorize?)
      end

      def colorless(value : String) : String
        value.gsub(/\e\[[\d;]+m/, "")
      end

      def colorless_size(value : String) : Int32
        colorless(value).size
      end
    end
  end
end
