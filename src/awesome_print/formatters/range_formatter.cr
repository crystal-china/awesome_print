module AwesomePrint
  module Formatters
    class RangeFormatter(R) < BaseFormatter
      getter range : R

      def initialize(@range : R, inspector : Inspector)
        super(inspector)
      end

      def format : String
        first = range.begin
        last = range.end
        String.build do |io|
          io << inspector.awesome(first) unless first.nil?
          io << colorize(operator, :hash)
          io << inspector.awesome(last) unless last.nil?
        end
      end

      private def operator : String
        range.excludes_end? ? "..." : ".."
      end
    end
  end
end
