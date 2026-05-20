# frozen_string_literal: true

require_relative "lib/sja_toolkit/version"

Gem::Specification.new do |spec|
  spec.name        = "sja-toolkit"
  spec.version     = SjaToolkit::VERSION
  spec.authors     = ["Syeda Juveria Afreen"]
  spec.email       = ["sja.affu765@gmail.com"]

  spec.summary     = "A multi-tool command-line toolkit for everyday file, data, and web chores."
  spec.description = <<~DESC
    SJA Toolkit (`sja`) is a single command-line interface that bundles a growing
    set of focused productivity tools: organize messy folders by file type, clean
    and profile CSV data, validate and pretty-print JSON, and scrape webpages into
    structured CSV. Every command ships with colored output, progress bars, and
    friendly error messages.
  DESC

  spec.homepage    = "https://github.com/sja-thedude/SJA-CLI-Toolkit"
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.0.0"

  spec.metadata["homepage_uri"]      = spec.homepage
  spec.metadata["source_code_uri"]   = spec.homepage
  spec.metadata["changelog_uri"]     = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"]   = "#{spec.homepage}/issues"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(__dir__) do
    Dir[
      "lib/**/*.rb",
      "bin/*",
      "exe/*",
      "*.md",
      "LICENSE*",
      "*.gemspec"
    ].reject { |f| File.directory?(f) }
  end

  spec.bindir      = "exe"
  spec.executables = ["sja"]
  spec.require_paths = ["lib"]

  # Runtime dependencies
  spec.add_dependency "colorize", "~> 1.1"
  spec.add_dependency "csv", "~> 3.3"
  spec.add_dependency "nokogiri", "~> 1.16"
  spec.add_dependency "ruby-progressbar", "~> 1.13"
  spec.add_dependency "thor", "~> 1.3"

  # Development dependencies
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.13"
  spec.add_development_dependency "rubocop", "~> 1.60"
  spec.add_development_dependency "webmock", "~> 3.23"
end
