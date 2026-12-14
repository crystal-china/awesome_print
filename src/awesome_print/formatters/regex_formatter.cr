module AwesomePrint
  module Formatters
    class RegexFormatter < BaseFormatter
      getter regex : Regex

      def initialize(@regex : Regex, inspector : Inspector)
        super(inspector)
      end

      def format : String
        inspected = regex.inspect
        return AwesomePrint.highlight_fragment(inspected, inspector) unless inspected.starts_with?('/')

        body, _, options = inspected.rpartition('/')

        String.build do |io|
          io << colorize("/", :array)
          io << colorize(body[1..], :string)
          io << colorize("/", :array)
          io << colorize(options, :symbol) unless options.empty?
        end
      end
    end
  end
end
