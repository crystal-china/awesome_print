module AwesomePrint
  module Formatters
    class StaticArrayFormatter(S) < ArrayFormatter(S)
      getter static_array : S

      def initialize(@static_array : S, inspector : Inspector)
        super(@static_array, inspector)
      end

      protected def empty_value : String
        "#{opening_token}#{closing_token}"
      end

      protected def opening_token : String
        colored_label_wrapper("StaticArray")[0]
      end

      protected def singleline_collection : String
        "#{opening_token}#{inline_values.join(", ")}#{closing_token}"
      end
    end
  end
end
