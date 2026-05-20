# frozen_string_literal: true

require "json"

RSpec.describe SjaToolkit::Commands::JsonFormatter do
  subject(:formatter) { described_class.new(file: file, options: options, ui: ui) }

  let(:options) { {} }
  let(:ui) { silent_ui }
  let(:file) { write_file("data.json", '{"b":2,"a":[1,2,{"x":true}],"c":null}') }

  it "validates well-formed JSON" do
    result = formatter.run
    expect(result[:valid]).to be(true)
  end

  it "pretty-prints to stdout by default" do
    out = StringIO.new
    described_class.new(file: file, options: {}, ui: SjaToolkit::UI.new(out: out, color: false)).run

    expect(out.string).to include(%(  "a": [))
    expect(out.string).to include("Valid JSON")
  end

  context "with --output" do
    let(:options) { { output: File.join(@tmpdir, "pretty.json") } }

    it "writes formatted JSON to the given path" do
      result = formatter.run
      expect(result[:output]).to end_with("pretty.json")
      expect(JSON.parse(File.read(result[:output]))).to eq("a" => [1, 2, { "x" => true }], "b" => 2, "c" => nil)
      expect(File.read(result[:output])).to include("\n")
    end
  end

  context "with --in-place" do
    let(:options) { { in_place: true } }

    it "overwrites the original file with formatted JSON" do
      formatter.run
      expect(File.read(file)).to include(%(  "a": [))
    end
  end

  context "with --compact" do
    let(:options) { { compact: true, output: File.join(@tmpdir, "min.json") } }

    it "minifies the JSON" do
      result = formatter.run
      expect(File.read(result[:output]).strip).to eq('{"b":2,"a":[1,2,{"x":true}],"c":null}')
    end
  end

  context "with --indent 4" do
    let(:options) { { indent: 4, output: File.join(@tmpdir, "four.json") } }

    it "indents with the requested number of spaces" do
      result = formatter.run
      expect(File.read(result[:output])).to include(%(    "a": [))
    end
  end

  context "with invalid JSON" do
    let(:file) { write_file("bad.json", '{"broken": ,}') }

    it "raises a ParseError describing the problem" do
      expect { formatter.run }.to raise_error(SjaToolkit::ParseError, /Invalid JSON/)
    end
  end

  context "with a missing file" do
    let(:file) { File.join(@tmpdir, "nope.json") }

    it "raises a PathError" do
      expect { formatter.run }.to raise_error(SjaToolkit::PathError, /not found/i)
    end
  end
end
