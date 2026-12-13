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
            return colorize_inspect_representation(@struct.inspect) unless inspector.raw
          {% end %}

          if inspector.multiline
            multiline_struct
          else
            single_line_struct
          end
        {% end %}
      end

      private def colorize_inspect_representation(inspected : String) : String
        return inspected unless inspector.colorize?
        return inspected unless match = /\A(?:(?:private|protected) )?(?:abstract )?def /.match(inspected)

        colorize_method_signature(inspected, match[0])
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

          colon_context = false
          while index < signature.size
            char = signature[index]

            if char == '"'
              closing = index + 1
              escaped = false
              while closing < signature.size
                current = signature[closing]
                if current == '"' && !escaped
                  break
                end
                escaped = current == '\\' && !escaped
                escaped = false unless current == '\\'
                closing += 1
              end
              io << colorize(signature[index..closing], :string)
              index = closing + 1
            elsif char.in?('(', ')', ',', ':')
              io << colorize(char.to_s, :hash)
              colon_context = char == ':'
              index += 1
            elsif colon_context && (char.alphanumeric? || char.in?('_', ':', '.', '?'))
              start = index
              while index < signature.size && (signature[index].alphanumeric? || signature[index].in?('_', ':', '.', '?'))
                index += 1
              end
              io << colorize(signature[start, index - start], :class)
              colon_context = false
            else
              io << char
              colon_context = false unless char.whitespace?
              index += 1
            end
          end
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
            "#{align(colored_key, width)}#{colorize(" = ", :hash)}#{render_field(index)}"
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
