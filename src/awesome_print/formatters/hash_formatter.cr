module AwesomePrint
  module Formatters
    # Keep the complete hash type so unions of differently typed hashes work.
    class HashFormatter(H) < BaseFormatter
      getter hash : H

      def initialize(@hash : H, inspector : Inspector)
        super(inspector)
      end

      def format : String
        return colorize("{}", :array) if hash.empty?

        keys = printable_keys
        width = left_width(keys)

        lines = mapping_lines(keys) do |key_string, value, key_type|
          indented do
            formatted_entry(key_string, value, key_type, width)
          end
        end

        braced_mapping(lines)
      end

      private def printable_keys
        entries = [] of {String, typeof(hash.first_value), Symbol}
        hash.each do |key, value|
          # Match recursive aliases to the tuple's inferred union type.
          entries << {format_key(key), value.as(typeof(hash.first_value)), key_type(key)}
        end

        if inspector.order.sorted?
          entries.sort_by { |entry| entry[0] }
        else
          entries
        end
      end

      private def left_width(keys) : Int32
        width = keys.max_of { |entry| colorless_size(entry[0]) }
        width + inspector.indent_size.abs
      end

      private def format_key(key) : String
        case key
        when Symbol
          case inspector.hash_format
          when .json?
            colorize(key.to_s.inspect, :string)
          when .rocket?
            colorize(key.inspect, :symbol)
          else
            colorize("#{key}:", :symbol)
          end
        when String
          colorize(key.inspect, :string)
        else
          key_inspector.awesome(key)
        end
      end

      private def formatted_entry(key_string : String, value, key_type : Symbol, width : Int32) : String
        prefix = case inspector.hash_format
                 when .json?
                   if key_type.in?({:symbol, :string})
                     "#{align(key_string, width)}#{colorize(": ", :hash)}"
                   else
                     "#{align(key_string, width)}#{colorize(" => ", :hash)}"
                   end
                 when .rocket?
                   "#{align(key_string, width)}#{colorize(" => ", :hash)}"
                 else
                   if key_type == :symbol
                     "#{align(key_string, width)} "
                   else
                     "#{align(key_string, width)}#{colorize(" => ", :hash)}"
                   end
                 end
        prefix_value(prefix) { inspector.awesome(value) }
      end

      private def key_type(key) : Symbol
        case key
        when Symbol then :symbol
        when String then :string
        else             :other
        end
      end

      private def key_inspector : Inspector
        @key_inspector ||= Inspector.new(
          indent_size: inspector.indent_size,
          multiline: false,
          width: inspector.width,
          index: inspector.index,
          limit: inspector.limit,
          raw: inspector.raw,
          colors_enabled: inspector.colors_enabled,
          show_backtrace: inspector.show_backtrace,
          backtrace_limit: inspector.backtrace_limit,
          object_id: inspector.object_id,
          order: inspector.order,
          hash_format: inspector.hash_format
        )
      end
    end
  end
end
