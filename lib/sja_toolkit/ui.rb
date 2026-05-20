# frozen_string_literal: true

require "colorize"
require "ruby-progressbar"
require "stringio"

module SjaToolkit
  # Thin presentation layer shared by every command. It centralises all the
  # colored output and progress-bar styling so the individual tools stay focused
  # on their logic and the whole toolkit looks and feels consistent.
  #
  # Colors can be disabled globally (handy for tests, pipes, or `NO_COLOR`) by
  # passing `color: false` or setting the NO_COLOR environment variable.
  class UI
    SYMBOLS = {
      success: "✔",
      error: "✖",
      warning: "!",
      info: "›",
      bullet: "•"
    }.freeze

    attr_reader :out

    def initialize(out: $stdout, color: nil)
      @out = out
      @color = color.nil? ? color_enabled_by_default? : color
      # colorize keeps a single global flag, so set it from this UI's decision
      # (disable when color is off, enable when it is on).
      String.disable_colorization(!@color)
    end

    def color?
      @color
    end

    # A bold banner used at the top of each command's output.
    def banner(title)
      line = "─" * (title.length + 4)
      out.puts
      out.puts paint("┌#{line}┐", :cyan)
      out.puts paint("│  #{title}  │", :cyan, :bold)
      out.puts paint("└#{line}┘", :cyan)
    end

    def success(message)
      out.puts "#{paint(SYMBOLS[:success], :green)} #{message}"
    end

    def error(message)
      out.puts "#{paint(SYMBOLS[:error], :red)} #{paint(message, :red)}"
    end

    def warn(message)
      out.puts "#{paint(SYMBOLS[:warning], :yellow)} #{paint(message, :yellow)}"
    end

    def info(message)
      out.puts "#{paint(SYMBOLS[:info], :blue)} #{message}"
    end

    def item(label, value = nil)
      bullet = paint(SYMBOLS[:bullet], :light_black)
      if value.nil?
        out.puts "  #{bullet} #{label}"
      else
        out.puts "  #{bullet} #{label}: #{paint(value.to_s, :light_white, :bold)}"
      end
    end

    def blank
      out.puts
    end

    def say(message)
      out.puts message
    end

    # Build a styled progress bar. When colors are disabled (tests/pipes) the bar
    # is silenced so it never pollutes captured output.
    def progress_bar(title, total)
      ProgressBar.create(
        title: title,
        total: [total, 1].max,
        format: "%t |%B| %p%% (%c/%C)",
        progress_mark: paint("█", :green),
        remainder_mark: paint("░", :light_black),
        output: @color ? out : StringIO.new
      )
    end

    # Apply one or more colorize modifiers, but only when color is enabled.
    def paint(text, *modifiers)
      return text unless @color

      modifiers.reduce(text.to_s) { |acc, mod| acc.colorize(mod) }
    end

    private

    def color_enabled_by_default?
      return false if ENV.key?("NO_COLOR")

      @out.respond_to?(:tty?) ? @out.tty? : false
    end
  end
end
