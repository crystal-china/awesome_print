module AwesomePrint
  module Formatters
    class NamedTupleFormatter(T) < BaseFormatter
      getter named_tuple : T

      def initialize(@named_tuple : T, inspector : Inspector)
        super(inspector)
      end

      def format : String
        return colorize("{}", :array) if named_tuple.empty?

        entries = printable_entries
        width = entries.max_of { |entry| colorless_size(entry[0]) } + inspector.indent_size.abs

        lines = mapping_lines(entries) do |key_string, value|
          indented do
            formatted_entry(key_string, value, width)
          end
        end

        braced_mapping(lines)
      end

      private def printable_entries
        entries = [] of {Symbol, typeof(named_tuple.values.to_a.first)}
        named_tuple.each do |key, value|
          entries << {key, value}
        end
        entries = entries.sort_by(&.[0].to_s) if inspector.order.sorted?

        entries.map do |key, value|
          {format_key(key), value}
        end
      end

      private def format_key(key) : String
        case inspector.hash_format
        when .json?
          colorize(key.to_s.inspect, :string)
        when .rocket?
          colorize(key.inspect, :symbol)
        else
          colorize("#{key}:", :symbol)
        end
      end

      private def formatted_entry(key_string : String, value, width : Int32) : String
        prefix = case inspector.hash_format
                 when .json?
                   "#{align(key_string, width)}#{colorize(": ", :hash)}"
                 when .rocket?
                   "#{align(key_string, width)}#{colorize(" => ", :hash)}"
                 else
                   "#{align(key_string, width)} "
                 end
        prefix_value(prefix) { inspector.awesome(value) }
      end
    end
  end
end
