# frozen_string_literal: true

module SjaToolkit
  # A tiny dependency-free ASCII table renderer. Used by the `stats` and
  # `web-scrape` summaries so the toolkit can print clean, aligned tables
  # without pulling in a heavier table gem.
  #
  #   Table.new(
  #     headings: %w[Column Type Missing],
  #     rows: [["name", "String", "0"], ["age", "Integer", "2"]]
  #   ).render
  #
  class Table
    def initialize(headings:, rows:)
      @headings = headings.map(&:to_s)
      @rows = rows.map { |row| row.map(&:to_s) }
    end

    # Returns the rendered table as a single string (with trailing newline).
    def render
      widths = column_widths
      lines = []
      lines << separator(widths, "┌", "┬", "┐")
      lines << row_line(@headings, widths)
      lines << separator(widths, "├", "┼", "┤")
      @rows.each { |row| lines << row_line(row, widths) }
      lines << separator(widths, "└", "┴", "┘")
      "#{lines.join("\n")}\n"
    end

    private

    def column_widths
      (0...@headings.length).map do |i|
        ([@headings[i]] + @rows.map { |r| r[i].to_s }).map(&:length).max
      end
    end

    def row_line(cells, widths)
      padded = cells.each_with_index.map { |cell, i| " #{cell.to_s.ljust(widths[i])} " }
      "│#{padded.join('│')}│"
    end

    def separator(widths, left, mid, right)
      segments = widths.map { |w| "─" * (w + 2) }
      "#{left}#{segments.join(mid)}#{right}"
    end
  end
end
