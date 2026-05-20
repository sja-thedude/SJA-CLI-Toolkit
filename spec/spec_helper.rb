# frozen_string_literal: true

require "sja_toolkit"
require "webmock/rspec"
require "tmpdir"
require "fileutils"
require "stringio"

RSpec.configure do |config|
  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.mock_with(:rspec) { |m| m.verify_partial_doubles = true }
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed

  # Each example runs inside its own throwaway temp directory, exposed as @tmpdir.
  config.around(:each) do |example|
    Dir.mktmpdir("sja-spec") do |dir|
      @tmpdir = dir
      example.run
    end
  end

  config.include(Module.new do
    # A UI that swallows all output and never colorizes — keeps test output clean
    # and lets specs assert on return values instead of terminal noise.
    def silent_ui
      SjaToolkit::UI.new(out: StringIO.new, color: false)
    end

    def tmp_path(name)
      File.join(@tmpdir, name)
    end

    def write_file(name, content)
      path = tmp_path(name)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, content)
      path
    end

    def capture_stdout
      original = $stdout
      $stdout = StringIO.new
      yield
      $stdout.string
    ensure
      $stdout = original
    end
  end)
end
