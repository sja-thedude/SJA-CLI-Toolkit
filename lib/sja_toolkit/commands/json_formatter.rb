# frozen_string_literal: true

require "json"
require_relative "base"

module SjaToolkit
  module Commands
    # Validates a JSON file and pretty-prints it. On success it can print to the
    # terminal, write a formatted copy, or rewrite the file in place. On failure
    # it reports the parser error along with the offending line when available.
    #
    # Options:
    #   :output   => write the formatted JSON to this path
    #   :in_place => overwrite the original file with the formatted version
    #   :indent   => number of spaces per indent level (default: 2)
    #   :compact  => minify instead of pretty-printing
    class JsonFormatter < Base
      def initialize(file:, **kwargs)
        super(**kwargs)
        @file = File.expand_path(file)
      end

      def run
        assert_file!(@file)
        ui.banner("JSON Formatter")
        ui.info("Validating: #{@file}")

        raw = File.read(@file)
        data = parse(raw)
        ui.success("Valid JSON.")
        report_structure(data)

        formatted = render(data)
        emit(formatted)

        { valid: true, output: @last_output, bytes: formatted.bytesize }
      end

      private

      attr_reader :file

      def parse(raw)
        JSON.parse(raw)
      rescue JSON::ParserError => e
        raise ParseError, "Invalid JSON: #{describe_parse_error(e, raw)}"
      end

      # Build a friendly, single-line description of a parser error and, when we
      # can locate it, the line number and a snippet of the offending line.
      def describe_parse_error(error, raw)
        message = error.message.tr("\n", " ").squeeze(" ").strip
        if (line_number = line_number_from(error))
          line = raw.lines[line_number - 1]&.strip
          message += " (line #{line_number}: #{truncate(line)})" if line
        end
        message
      end

      def line_number_from(error)
        match = error.message.match(/line (\d+)/i)
        match && match[1].to_i
      end

      def render(data)
        if compact?
          JSON.generate(data)
        else
          indent = " " * indent_size
          JSON.pretty_generate(data, indent: indent)
        end
      end

      def emit(formatted)
        if in_place?
          File.write(@file, "#{formatted}\n")
          @last_output = @file
          ui.success("Formatted in place: #{@file}")
        elsif options[:output]
          destination = File.expand_path(options[:output])
          File.write(destination, "#{formatted}\n")
          @last_output = destination
          ui.success("Formatted JSON written to #{destination}")
        else
          @last_output = nil
          ui.blank
          ui.say(highlight(formatted))
        end
      end

      def report_structure(data)
        ui.item("Top-level type", json_type(data))
        ui.item("Total keys", count_keys(data))
        ui.item("Max depth", depth(data))
      end

      # A light, optional syntax highlight for terminal output. Keys are cyan,
      # strings green, numbers/booleans yellow. Falls back to plain text when
      # color is disabled.
      def highlight(text)
        return text unless ui.color?

        text.gsub(/"(\\.|[^"\\])*"(?=\s*:)/) { |m| ui.paint(m, :cyan) }
            .gsub(/:\s*"(\\.|[^"\\])*"/) { |m| m.sub(/"(\\.|[^"\\])*"/) { |s| ui.paint(s, :green) } }
            .gsub(/:\s*(-?\d+(?:\.\d+)?|true|false|null)/) do |m|
          m.sub(/(-?\d+(?:\.\d+)?|true|false|null)/) do |s|
            ui.paint(s, :yellow)
          end
        end
      end

      def json_type(value)
        case value
        when Hash then "Object"
        when Array then "Array"
        when String then "String"
        when Numeric then "Number"
        when true, false then "Boolean"
        when nil then "Null"
        else value.class.to_s
        end
      end

      def count_keys(value)
        case value
        when Hash then value.size + value.values.sum { |v| count_keys(v) }
        when Array then value.sum { |v| count_keys(v) }
        else 0
        end
      end

      def depth(value, current = 1)
        case value
        when Hash then value.empty? ? current : value.values.map { |v| depth(v, current + 1) }.max
        when Array then value.empty? ? current : value.map { |v| depth(v, current + 1) }.max
        else current
        end
      end

      def truncate(text, limit = 60)
        return text if text.nil? || text.length <= limit

        "#{text[0, limit]}…"
      end

      def indent_size
        size = options.fetch(:indent, 2).to_i
        size.positive? ? size : 2
      end

      def compact? = options.fetch(:compact, false)
      def in_place? = options.fetch(:in_place, false)
    end
  end
end
