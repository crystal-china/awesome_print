module AwesomePrint
  module Formatters
    # Keep the complete array type so unions such as Array(Int32) | Array(String) work.
    class ArrayFormatter(A) < BaseFormatter
      getter array : A

      def initialize(@array : A, inspector : Inspector)
        super(inspector)
      end

      def format : String
        return empty_value if array.empty?

        if inspector.multiline
          multiline_indexed_collection(array, opening_token, closing_token)
        else
          singleline_collection
        end
      end

      def write(io : IO) : Nil
        if array.empty?
          io << empty_value
          return
        end

        if inspector.multiline
          write_multiline_indexed_collection(io, array, opening_token, closing_token)
        else
          write_inline_collection(io, array, opening_token, closing_token, spacing: inline_spacing)
        end
      end

      protected def empty_value : String
        colorize("[]", :array)
      end

      protected def opening_token : String
        colorize("[", :array)
      end

      protected def closing_token : String
        colorize("]", :array)
      end

      protected def singleline_collection : String
        spacing = inline_spacing ? " " : ""
        "#{opening_token}#{spacing}#{inline_values.join(", ")}#{spacing}#{closing_token}"
      end

      protected def inline_spacing : Bool
        true
      end

      protected def inline_values : Array(String)
        inline_collection_values(array)
      end
    end
  end
end
