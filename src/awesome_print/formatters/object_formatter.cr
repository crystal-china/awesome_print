module AwesomePrint
  module Formatters
    class ObjectFormatter(T) < BaseFormatter
      getter object : T

      def initialize(@object : T, inspector : Inspector)
        super(inspector)
      end

      def format : String
        {% if T.instance_vars.empty? %}
          object.pretty_inspect(indent: inspector.indent_size).to_s
        {% else %}
          if inspector.multiline
            multiline_object
          else
            single_line_object
          end
        {% end %}
      end

      private def multiline_object : String
        data = field_lines
        "#{object_prefix} #{colorize("{", :array)}\n#{data.join(",\n")}\n#{indent}#{colorize("}", :array)}#{object_suffix}"
      end

      private def single_line_object : String
        "#{object_prefix} #{colorize("{", :array)} #{field_lines.join(", ")} #{colorize("}", :array)}#{object_suffix}"
      end

      private def field_lines : Array(String)
        entries = field_entries
        width = entries.max_of { |entry| colorless_size(entry[0]) } + inspector.indent_size.abs

        mapping_lines(entries) do |colored_key, index, _recursive|
          indented do
            "#{align(colored_key, width)}#{colorize(" = ", :hash)}#{render_field(index)}"
          end
        end
      end

      private def field_entries : Array({String, Int32, Bool})
        entries = [] of {String, Int32, Bool}

        {% for ivar, index in T.instance_vars %}
          key = colorize("@{{ ivar.id }}", :variable)
          value = @object.@{{ ivar.id }}
          entries << {key, {{ index }}, inspector.recursive_reference?(value)}
        {% end %}

        if inspector.order.sorted?
          entries.sort_by do |entry|
            colored_key, _index, recursive = entry
            {recursive ? 1 : 0, field_name(colored_key)}
          end
        else
          regular, recursive = entries.partition { |entry| !entry[2] }
          regular + recursive
        end
      end

      private def render_field(index : Int32) : String
        {% begin %}
          case index
          {% for ivar, index in T.instance_vars %}
            when {{ index }}
              inspector.awesome(@object.@{{ ivar.id }})
          {% end %}
          else
            raise IndexError.new("Invalid field index: #{index}")
          end
        {% end %}
      end

      protected def mapping_omission(first, last) : String
        "#{omitted_field_label(first)} .. #{omitted_field_label(last)}"
      end

      private def omitted_field_label(entry) : String
        key, index, recursive = entry
        # Cycle placeholders do not descend into the omitted object.
        recursive ? "#{key}#{colorize(" = ", :hash)}#{render_field(index)}" : key
      end

      private def field_name(colored_key : String) : String
        colorless(colored_key)
      end

      private def object_prefix : String
        {% if T < Reference %}
          String.build do |io|
            io << colorize("#<", :hash)
            io << colorize({{ T.name.stringify }}, :class)
            if inspector.object_id
              io << colorize(":0x", :hash)
              io << colorize(object.object_id.to_s(16), :number)
            end
          end
        {% else %}
          colorize({{ T.name.stringify }}, :class)
        {% end %}
      end

      private def object_suffix : String
        {% if T < Reference %}
          colorize(">", :hash)
        {% else %}
          ""
        {% end %}
      end
    end
  end
end
