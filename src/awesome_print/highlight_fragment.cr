module AwesomePrint
  # Adds ANSI colors to a Crystal source fragment without changing its text.
  # Returns the source unchanged when inspector.colorize? is false.
  # Layout, truncation, and raw handling remain the caller's responsibility.
  def self.highlight_fragment(source : String, inspector : Inspector) : String
    return source unless inspector.colorize?

    # Recognize tokens independently of nesting; a symbol's colon is not a type annotation.
    source.gsub(/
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
        Colors.apply(category, token, inspector.colorize?)
      else
        token
      end
    end
  end
end
