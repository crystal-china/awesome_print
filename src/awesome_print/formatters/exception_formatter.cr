module AwesomePrint
  module Formatters
    class ExceptionFormatter < BaseFormatter
      getter exception : Exception

      def initialize(@exception : Exception, inspector : Inspector)
        super(inspector)
      end

      def format : String
        String.build { |io| write_exception(io, exception) }
      end

      private def write_exception(io : IO, error : Exception) : Nil
        io << exception_header(error)

        indented do
          if inspector.show_backtrace
            frames = limited_backtrace(error.backtrace?)
            frames.each do |frame|
              io << '\n'
              io << indent
              io << frame_prefix(frame)
              io << format_frame(frame)
            end
          end

          if cause = error.cause
            io << '\n'
            io << indent
            io << colorize("caused by:", :keyword)
            indented do
              io << '\n' << indent
              write_exception(io, cause)
            end
          end
        end
      end

      private def exception_header(error : Exception) : String
        String.build do |io|
          io << colorize(error.class.to_s, :class)
          io << colorize("(", :array)
          io << Colors.string(error.message.inspect, inspector.colorize?)
          io << colorize(")", :array)
        end
      end

      private def limited_backtrace(backtrace : Array(String)?) : Array(String)
        return [] of String unless backtrace

        frames = backtrace
        limit = inspector.backtrace_limit
        return frames if limit <= 0 || frames.size <= limit

        visible = frames.first(limit)
        visible + ["... #{frames.size - limit} more frames"]
      end

      private def format_frame(frame : String) : String
        if frame.starts_with?("... ")
          colorize(frame, :hash)
        else
          normalized = relative_frame(frame)
          if in_project_frame?(frame)
            color_project_frame(normalized)
          elsif deemphasized_frame?(frame)
            colorize(normalized, :grayish)
          elsif in_runtime_frame?(frame)
            colorize(normalized, :grayish)
          else
            colorize(normalized, :pale)
          end
        end
      end

      private def frame_prefix(frame : String) : String
        if deemphasized_frame?(frame)
          colorize("from ", :grayish)
        elsif in_runtime_frame?(frame)
          colorize("from ", :grayish)
        else
          "from "
        end
      end

      private def color_project_frame(frame : String) : String
        if match = frame.match(/^(.+?)(:\d+:\d+)( in .+)?$/)
          String.build do |io|
            io << colorize(match[1], :string)
            io << colorize(match[2], :number)
            io << colorize(match[3]? || "", :hash)
          end
        else
          colorize(frame, :string)
        end
      end

      private def in_project_frame?(frame : String) : Bool
        root = "#{Dir.current}/"
        frame.includes?(root) || frame.starts_with?(Dir.current)
      end

      private def in_runtime_frame?(frame : String) : Bool
        frame.includes?("/share/crystal/src/") || frame.includes?("/lib/crystal/")
      end

      private def deemphasized_frame?(frame : String) : Bool
        frame.includes?("/usr/lib") || frame.includes?(".cache") || frame.includes?("???")
      end

      private def relative_frame(frame : String) : String
        root = "#{Dir.current}/"
        frame.gsub(root, "")
      end
    end
  end
end
