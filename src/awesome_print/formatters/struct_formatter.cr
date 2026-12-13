module AwesomePrint
  module Formatters
    class StructFormatter(T) < BaseFormatter
      getter struct : T

      def initialize(@struct : T, inspector : Inspector)
        super(inspector)
      end

      def format : String
        {% if T.instance_vars.empty? %}
          @struct.pretty_inspect(indent: inspector.indent_size).to_s
        {% else %}
          {% if T.overrides?(Struct, "inspect") %}
            return format_inspect_representation(@struct.inspect) unless inspector.raw
          {% end %}

          if inspector.multiline
            multiline_struct
          else
            single_line_struct
          end
        {% end %}
      end

      private def format_inspect_representation(inspected : String) : String
        return inspected unless match = /\A(?:(?:private|protected) )?(?:abstract )?def /.match(inspected)

        if inspector.multiline && (width = inspector.width) && inspector.current_column + inspected.size > width && !inspected.includes?('\n')
          if (opening = inspected.index('(', match[0].size)) && (arguments = method_arguments(inspected, opening))
            parts, closing = arguments
            return layout_method_signature(inspected, match[0], opening, parts, closing) unless parts.empty?
          end
        end

        return inspected unless inspector.colorize?
        colorize_method_signature(inspected, match[0])
      end

      private def layout_method_signature(signature : String, prefix : String, opening : Int32, parts : Array(String), closing : Int32) : String
        AwesomePrint.layout(inspector) do |layout|
          layout.group do
            layout.text(colorize_method_signature(signature[0..opening], prefix))
            layout.nest do
              layout.breakable("")
              parts.each_with_index do |part, index|
                layout.text(AwesomePrint.highlight_fragment(part, inspector))
                unless index == parts.size - 1
                  layout.text(",")
                  layout.breakable
                end
              end
            end
            layout.breakable("")
            layout.text(AwesomePrint.highlight_fragment(signature[closing..], inspector))
          end
        end
      end

      # Only separate outer arguments; nested expressions and quoted literals stay intact.
      private def method_arguments(signature : String, opening : Int32) : {Array(String), Int32}?
        parts = [] of String
        start = opening + 1
        depth = 0
        quote = nil.as(Char?)
        escaped = false

        (start...signature.size).each do |index|
          char = signature[index]
          if quote
            if escaped
              escaped = false
            elsif char == '\\'
              escaped = true
            elsif char == quote
              quote = nil
            end
            next
          end

          case char
          when '"', '\'', '/'
            quote = char
          when '%', '#'
            return nil
          when '(', '[', '{'
            depth += 1
          when ')'
            if depth == 0
              part = signature[start...index].strip
              parts << part unless part.empty?
              return {parts, index}
            end
            depth -= 1
          when ']', '}'
            depth -= 1
          when ','
            if depth == 0
              parts << signature[start...index].strip
              start = index + 1
            end
          end
        end
        nil
      end

      private def colorize_method_signature(signature : String, prefix : String) : String
        String.build do |io|
          prefix.split.each do |keyword|
            io << colorize(keyword, :keyword) << ' '
          end

          index = prefix.size
          while index < signature.size && signature[index] != '('
            index += 1
          end

          io << colorize(signature[prefix.size, index - prefix.size], :symbol)

          io << AwesomePrint.highlight_fragment(signature[index..], inspector)
        end
      end

      private def multiline_struct : String
        data = field_lines
        "#{struct_prefix} #{colorize("{", :array)}\n#{data.join(",\n")}\n#{indent}#{colorize("}", :array)}"
      end

      private def single_line_struct : String
        "#{struct_prefix} #{colorize("{", :array)} #{field_lines.join(", ")} #{colorize("}", :array)}"
      end

      private def field_lines : Array(String)
        entries = field_entries
        width = entries.max_of { |entry| colorless_size(entry[0]) } + inspector.indent_size.abs

        mapping_lines(entries) do |colored_key, index|
          indented do
            prefix_value("#{align(colored_key, width)}#{colorize(" = ", :hash)}") { render_field(index) }
          end
        end
      end

      private def field_entries : Array({String, Int32})
        entries = [] of {String, Int32}

        {% for ivar, index in T.instance_vars %}
          key = colorize("@{{ ivar.id }}", :variable)
          entries << {key, {{ index }}}
        {% end %}

        if inspector.order.sorted?
          entries.sort_by { |entry| colorless(entry[0]) }
        else
          entries
        end
      end

      private def render_field(index : Int32) : String
        {% begin %}
          case index
          {% for ivar, index in T.instance_vars %}
            when {{ index }}
              inspector.awesome(@struct.@{{ ivar.id }})
          {% end %}
          else
            raise IndexError.new("Invalid field index: #{index}")
          end
        {% end %}
      end

      private def struct_prefix : String
        colorize({{ T.name.stringify }}, :class)
      end
    end
  end
end
