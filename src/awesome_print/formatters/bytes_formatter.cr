module AwesomePrint
  module Formatters
    class BytesFormatter < SliceFormatter(Bytes)
      def initialize(bytes : Bytes, inspector : Inspector)
        super(bytes, inspector)
      end

      protected def label : String
        "Bytes"
      end
    end
  end
end
