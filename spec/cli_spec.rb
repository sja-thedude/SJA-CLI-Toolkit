# frozen_string_literal: true

RSpec.describe SjaToolkit::CLI do
  it "prints the version" do
    output = capture_stdout { described_class.start(["version"]) }
    expect(output).to include(SjaToolkit::VERSION)
  end

  it "lists every tool in its help output" do
    output = capture_stdout { described_class.start(["help"]) }

    expect(output).to include("file-organizer")
    expect(output).to include("csv-clean")
    expect(output).to include("json-format")
    expect(output).to include("web-scrape")
    expect(output).to include("stats")
  end

  it "dispatches the dashed file-organizer command" do
    dir = File.join(@tmpdir, "inbox")
    FileUtils.mkdir_p(dir)
    FileUtils.touch(File.join(dir, "photo.jpg"))

    capture_stdout { described_class.start(["file-organizer", dir, "--no-color"]) }

    expect(File).to exist(File.join(dir, "Images", "photo.jpg"))
  end

  it "dispatches the dashed json-format command" do
    file = write_file("data.json", '{"a":1}')
    output = capture_stdout { described_class.start(["json-format", file, "--no-color"]) }
    expect(output).to include("Valid JSON")
  end

  it "exits non-zero with a friendly message on a missing file" do
    expect do
      capture_stdout { described_class.start(["stats", File.join(@tmpdir, "nope.csv")]) }
    end.to raise_error(SystemExit) { |error| expect(error.status).to eq(1) }
  end
end
