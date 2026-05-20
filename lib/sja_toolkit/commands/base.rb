# frozen_string_literal: true

require_relative "../ui"
require_relative "../errors"

module SjaToolkit
  module Commands
    # Shared scaffolding for every command. Each tool subclasses this, receives a
    # parsed set of options plus a UI instance, and implements `#run`.
    #
    # Keeping the logic in plain command objects (rather than directly in the Thor
    # CLI) keeps the tools easy to unit-test in isolation.
    class Base
      attr_reader :options, :ui

      def initialize(options: {}, ui: UI.new)
        @options = normalize_options(options)
        @ui = ui
      end

      def run
        raise NotImplementedError, "#{self.class} must implement #run"
      end

      private

      # Thor options arrive as a HashWithIndifferentAccess-like object; turn it
      # into a plain hash with symbol keys so commands can treat them uniformly.
      def normalize_options(options)
        options.each_with_object({}) do |(key, value), memo|
          memo[key.to_sym] = value
        end
      end

      def assert_file!(path)
        raise PathError, "File not found: #{path}" unless File.exist?(path)
        raise PathError, "Expected a file but got a directory: #{path}" if File.directory?(path)
        raise PathError, "File is not readable: #{path}" unless File.readable?(path)
      end

      def assert_directory!(path)
        raise PathError, "Path not found: #{path}" unless File.exist?(path)
        raise PathError, "Expected a directory but got a file: #{path}" unless File.directory?(path)
      end

      # Format a byte count into a human-friendly string (1.2 MB, 340 KB, ...).
      def human_size(bytes)
        units = %w[B KB MB GB TB]
        size = bytes.to_f
        unit = 0
        while size >= 1024 && unit < units.length - 1
          size /= 1024
          unit += 1
        end
        format(unit.zero? ? "%d %s" : "%.1f %s", size, units[unit])
      end
    end
  end
end
