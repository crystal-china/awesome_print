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

          # Recognize tokens independently of nesting; a symbol's colon is not a type annotation.
          tail = signature[index..].gsub(/
            (?<string>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')
            | (?<symbol>:"(?:\\.|[^"\\])*"|:[\p{L}_][\p{L}\p{N}_]*[!?=]?)
            | (?<identifier>[\p{L}_][\p{L}\p{N}_]*(?:::[\p{L}_][\p{L}\p{N}_]*)*)
            | (?<number>\d+(?:_\d+)*(?:\.\d+(?:_\d+)*)?(?:_[iuf]\d+)?)
            | (?<punctuation>::|->|[()\[\]{},:|?*&=])
          /x) do |token, match|
            category = if match["string"]?
                         :string
                       elsif match["symbol"]?
                         :symbol
                       elsif match["number"]?
                         :number
                       elsif match["punctuation"]?
                         :hash
                       else
                         case token
                         when "forall" then :keyword
                         when "true"   then :trueclass
                         when "false"  then :falseclass
                         when "nil"    then :nilclass
                         else
                           :class if token[0].uppercase?
                         end
                       end

            if category
              colorize(token, category)
            else
              token
            end
          end
          io << tail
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
