module AwesomePrint
  module Formatters
    class RangeFormatter(R) < BaseFormatter
      getter range : R

      def initialize(@range : R, inspector : Inspector)
        super(inspector)
      end

      def format : String
        "#{inspector.awesome(range.begin)}#{colorize(operator, :hash)}#{inspector.awesome(range.end)}"
      end

      private def operator : String
        range.excludes_end? ? "..." : ".."
      end
    end
  end
end
