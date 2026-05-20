# frozen_string_literal: true

require "csv"
require "date"
require_relative "base"
require_relative "../table"

module SjaToolkit
  module Commands
    # Profiles a CSV file: row/column counts, per-column inferred data type,
    # missing-value counts, unique-value counts, and basic numeric summaries
    # (min/max/mean) where applicable.
    #
    # Options:
    #   :no_header => treat the first row as data and auto-name the columns
    class Stats < Base
      def initialize(file:, **kwargs)
        super(**kwargs)
        @file = File.expand_path(file)
      end

      def run
        assert_file!(@file)
        ui.banner("CSV Stats")
        ui.info("Analyzing: #{@file}")

        rows = parse_rows
        headers = resolve_headers(rows)
        data = headers && header? ? rows.drop(1) : rows

        columns = profile(headers, data)
        overview(headers, data)
        render_table(columns)

        build_summary(headers, data, columns)
      end

      private

      attr_reader :file

      def parse_rows
        rows = CSV.read(@file)
        raise ParseError, "The CSV file is empty." if rows.empty?

        rows
      rescue CSV::MalformedCSVError => e
        raise ParseError, "Could not parse CSV (#{e.message.split("\n").first})."
      end

      def resolve_headers(rows)
        first = rows.first
        return first.map { |h| h.to_s.strip } if header?

        Array.new(first.length) { |i| "column_#{i + 1}" }
      end

      def profile(headers, data)
        bar = ui.progress_bar("Profiling", headers.length)
        headers.each_with_index.map do |name, index|
          values = data.map { |row| row[index] }
          bar.increment
          analyze_column(name, values)
        end
      end

      def analyze_column(name, values)
        present = values.reject { |v| blank?(v) }
        missing = values.length - present.length
        {
          name: name,
          type: infer_type(present),
          missing: missing,
          missing_pct: values.empty? ? 0.0 : (missing.to_f / values.length * 100),
          unique: present.map { |v| v.to_s.strip }.uniq.length,
          summary: numeric_summary(present)
        }
      end

      # Infer a column's dominant type from its non-blank values.
      def infer_type(values)
        return "empty" if values.empty?

        types = values.map { |v| value_type(v.to_s.strip) }.uniq
        return types.first if types.length == 1

        # Integers mixed with floats are still "float" overall.
        return "float" if (types - %w[integer float]).empty?

        "mixed"
      end

      def value_type(value)
        return "integer" if value.match?(/\A[+-]?\d+\z/)
        return "float" if value.match?(/\A[+-]?\d*\.\d+\z/)
        return "boolean" if %w[true false yes no].include?(value.downcase)
        return "date" if date?(value)

        "string"
      end

      def date?(value)
        return false unless value.match?(%r{\A\d{4}[-/]\d{1,2}[-/]\d{1,2}\z}) ||
                            value.match?(%r{\A\d{1,2}[-/]\d{1,2}[-/]\d{2,4}\z})

        Date.parse(value)
        true
      rescue ArgumentError
        false
      end

      def numeric_summary(values)
        numbers = values.map { |v| Float(v.to_s.strip, exception: false) }.compact
        return nil if numbers.empty? || numbers.length < values.length

        {
          min: numbers.min,
          max: numbers.max,
          mean: (numbers.sum / numbers.length)
        }
      end

      def overview(headers, data)
        total_missing = data.sum { |row| headers.each_index.count { |i| blank?(row[i]) } }
        ui.blank
        ui.success("Profiled #{data.length} #{data.length == 1 ? 'row' : 'rows'} across #{headers.length} columns.")
        ui.item("Rows", data.length)
        ui.item("Columns", headers.length)
        ui.item("Total missing values", total_missing)
        ui.blank
      end

      def render_table(columns)
        rows = columns.map do |col|
          [
            col[:name],
            col[:type],
            "#{col[:missing]} (#{format('%.1f', col[:missing_pct])}%)",
            col[:unique],
            format_summary(col[:summary])
          ]
        end

        table = Table.new(
          headings: ["Column", "Type", "Missing", "Unique", "Min / Max / Mean"],
          rows: rows
        )
        ui.say(ui.paint(table.render, :cyan))
      end

      def format_summary(summary)
        return "—" if summary.nil?

        "#{trim(summary[:min])} / #{trim(summary[:max])} / #{trim(summary[:mean].round(2))}"
      end

      def trim(number)
        return number.to_i.to_s if number == number.to_i

        number.to_s
      end

      def build_summary(headers, data, columns)
        {
          rows: data.length,
          columns: headers.length,
          total_missing: columns.sum { |c| c[:missing] },
          column_stats: columns
        }
      end

      def blank?(value)
        value.nil? || value.to_s.strip.empty?
      end

      def header?
        !options.fetch(:no_header, false)
      end
    end
  end
end
