# frozen_string_literal: true

require "thor"

require_relative "version"
require_relative "ui"
require_relative "errors"
require_relative "commands/file_organizer"
require_relative "commands/csv_cleaner"
require_relative "commands/json_formatter"
require_relative "commands/web_scraper"
require_relative "commands/stats"

module SjaToolkit
  # The Thor-powered command-line interface. Every subcommand is a thin wrapper
  # that builds the matching command object and runs it inside a shared error
  # handler, so all tools share the same UX and failure behavior.
  class CLI < Thor
    package_name "SJA Toolkit"

    def self.exit_on_failure?
      true
    end

    class_option :no_color, type: :boolean, default: false,
                            desc: "Disable colored output (also respects the NO_COLOR env var)"

    desc "file-organizer PATH", "Sort the files in a directory into folders by type"
    long_desc <<~LONGDESC, wrap: false
      Scans PATH and moves each file into a category sub-folder based on its
      extension: Images, Documents, Videos, Audio, Code, Archives, or Other.

      Examples:
        sja file-organizer ~/Downloads
        sja file-organizer ~/Downloads --dry-run
        sja file-organizer ~/Downloads --recursive --copy
    LONGDESC
    method_option :recursive, type: :boolean, default: false, aliases: "-r",
                              desc: "Organize files in nested sub-directories too"
    method_option :dry_run, type: :boolean, default: false, aliases: "-d",
                            desc: "Preview the changes without moving any files"
    method_option :copy, type: :boolean, default: false, aliases: "-c",
                         desc: "Copy files into category folders instead of moving them"
    def file_organizer(path)
      run_command { Commands::FileOrganizer.new(path: path, options: options, ui: ui) }
    end
    map "file-organizer" => :file_organizer

    desc "csv-clean FILE", "Trim whitespace, drop blank rows, and remove duplicate rows from a CSV"
    long_desc <<~LONGDESC, wrap: false
      Reads FILE, trims surrounding whitespace from every cell, removes fully
      blank rows and exact duplicate rows, then writes a cleaned copy.

      Examples:
        sja csv-clean data.csv
        sja csv-clean data.csv --output clean.csv
        sja csv-clean data.csv --no-header --keep-duplicates
    LONGDESC
    method_option :output, type: :string, aliases: "-o",
                           desc: "Where to write the cleaned CSV (default: <name>_cleaned.csv)"
    method_option :no_header, type: :boolean, default: false,
                              desc: "Treat the first row as data instead of a header"
    method_option :keep_duplicates, type: :boolean, default: false,
                                    desc: "Keep duplicate rows instead of removing them"
    def csv_clean(file)
      run_command { Commands::CsvCleaner.new(file: file, options: options, ui: ui) }
    end
    map "csv-clean" => :csv_clean

    desc "json-format FILE", "Validate and pretty-print a JSON file"
    long_desc <<~LONGDESC, wrap: false
      Parses FILE, validates that it is well-formed JSON, reports its structure,
      and pretty-prints it. By default the result is printed to the terminal; use
      --output or --in-place to save it.

      Examples:
        sja json-format config.json
        sja json-format config.json --in-place
        sja json-format config.json --output pretty.json --indent 4
        sja json-format config.json --compact
    LONGDESC
    method_option :output, type: :string, aliases: "-o",
                           desc: "Write the formatted JSON to this path"
    method_option :in_place, type: :boolean, default: false, aliases: "-i",
                             desc: "Overwrite the original file with the formatted version"
    method_option :indent, type: :numeric, default: 2,
                           desc: "Spaces per indent level (default: 2)"
    method_option :compact, type: :boolean, default: false,
                            desc: "Minify the JSON instead of pretty-printing"
    def json_format(file)
      run_command { Commands::JsonFormatter.new(file: file, options: options, ui: ui) }
    end
    map "json-format" => :json_format

    desc "web-scrape URL", "Scrape links, headings, and images from a webpage into a CSV"
    long_desc <<~LONGDESC, wrap: false
      Fetches URL, extracts every link, heading (h1-h6), and image, resolves
      relative URLs to absolute ones, and writes everything to a single CSV.

      Examples:
        sja web-scrape https://example.com
        sja web-scrape example.com --output links.csv
        sja web-scrape https://example.com --timeout 30
    LONGDESC
    method_option :output, type: :string, aliases: "-o",
                           desc: "Where to write the CSV (default: scrape_<host>_<timestamp>.csv)"
    method_option :timeout, type: :numeric, default: 15,
                            desc: "Request timeout in seconds (default: 15)"
    def web_scrape(url)
      run_command { Commands::WebScraper.new(url: url, options: options, ui: ui) }
    end
    map "web-scrape" => :web_scrape

    desc "stats FILE", "Show summary statistics for a CSV (rows, columns, types, missing values)"
    long_desc <<~LONGDESC, wrap: false
      Profiles FILE and prints a table with each column's inferred data type,
      number of missing values, number of unique values, and—for numeric
      columns—min, max, and mean.

      Examples:
        sja stats data.csv
        sja stats data.csv --no-header
    LONGDESC
    method_option :no_header, type: :boolean, default: false,
                              desc: "Treat the first row as data and auto-name columns"
    def stats(file)
      run_command { Commands::Stats.new(file: file, options: options, ui: ui) }
    end

    desc "version", "Print the SJA Toolkit version"
    def version
      ui.say("SJA Toolkit v#{SjaToolkit::VERSION}")
    end
    map %w[--version -v] => :version

    private

    def ui
      @ui ||= UI.new(color: options[:no_color] ? false : nil)
    end

    # Runs a command object built by the block, translating expected failures
    # into clean, colored messages and appropriate exit codes.
    def run_command
      yield.run
    rescue SjaToolkit::Error => e
      ui.error(e.message)
      exit 1
    rescue Interrupt
      ui.blank
      ui.warn("Interrupted.")
      exit 130
    rescue StandardError => e
      ui.error("Unexpected error: #{e.message}")
      ui.info("If this looks like a bug, please report it at #{SjaToolkit::ISSUES_URL}")
      exit 1
    end
  end
end
