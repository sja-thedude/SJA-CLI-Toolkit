# frozen_string_literal: true

require_relative "sja_toolkit/version"

# SjaToolkit is a single command-line interface that bundles a growing set of
# focused productivity tools (file organizing, CSV cleaning/profiling, JSON
# formatting, and web scraping) under one `sja` command.
module SjaToolkit
  HOMEPAGE_URL = "https://github.com/sja-thedude/SJA-CLI-Toolkit"
  ISSUES_URL = "#{HOMEPAGE_URL}/issues".freeze
end

require_relative "sja_toolkit/errors"
require_relative "sja_toolkit/ui"
require_relative "sja_toolkit/table"
require_relative "sja_toolkit/commands/base"
require_relative "sja_toolkit/commands/file_organizer"
require_relative "sja_toolkit/commands/csv_cleaner"
require_relative "sja_toolkit/commands/json_formatter"
require_relative "sja_toolkit/commands/web_scraper"
require_relative "sja_toolkit/commands/stats"
require_relative "sja_toolkit/cli"
