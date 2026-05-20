# frozen_string_literal: true

module SjaToolkit
  # Base class for every error raised on purpose by the toolkit. Anything that
  # subclasses this is treated as a "clean" failure: the CLI prints the message
  # in red and exits with a non-zero status instead of dumping a backtrace.
  class Error < StandardError; end

  # Raised when a path argument does not exist or is the wrong type.
  class PathError < Error; end

  # Raised when an input file cannot be parsed (bad CSV, invalid JSON, ...).
  class ParseError < Error; end

  # Raised when a network request fails (timeout, bad status, DNS, ...).
  class NetworkError < Error; end

  # Raised when the user passes an invalid combination of options.
  class UsageError < Error; end
end
