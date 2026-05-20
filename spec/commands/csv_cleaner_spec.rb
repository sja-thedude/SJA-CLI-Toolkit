# frozen_string_literal: true

require "csv"

RSpec.describe SjaToolkit::Commands::CsvCleaner do
  subject(:cleaner) { described_class.new(file: file, options: options, ui: silent_ui) }

  let(:options) { {} }
  let(:messy) do
    <<~CSV
      name, age ,city
       Alice ,30, NYC#{' '}
      Bob,25,LA
      Bob,25,LA

        ,  ,
      Carol, ,Boston
    CSV
  end
  let(:file) { write_file("data.csv", messy) }

  it "trims whitespace, drops blank rows, and removes duplicates" do
    summary = cleaner.run
    rows = CSV.read(summary[:output])

    expect(rows).to eq([
                         %w[name age city],
                         %w[Alice 30 NYC],
                         %w[Bob 25 LA],
                         ["Carol", nil, "Boston"]
                       ])
  end

  it "reports counts of what changed" do
    summary = cleaner.run

    expect(summary[:rows_read]).to eq(6)
    expect(summary[:empty_removed]).to eq(2)
    expect(summary[:duplicates_removed]).to eq(1)
    expect(summary[:rows_written]).to eq(3)
  end

  it "defaults the output name to <name>_cleaned.csv" do
    summary = cleaner.run
    expect(File.basename(summary[:output])).to eq("data_cleaned.csv")
  end

  context "with a custom --output" do
    let(:options) { { output: File.join(@tmpdir, "out.csv") } }

    it "writes to the requested path" do
      summary = cleaner.run
      expect(summary[:output]).to end_with("out.csv")
      expect(File).to exist(summary[:output])
    end
  end

  context "with --keep-duplicates" do
    let(:options) { { keep_duplicates: true } }

    it "preserves duplicate rows" do
      summary = cleaner.run
      expect(summary[:duplicates_removed]).to eq(0)
      expect(summary[:rows_written]).to eq(4)
    end
  end

  context "with --no-header" do
    let(:options) { { no_header: true } }

    it "treats the first row as data" do
      summary = cleaner.run
      rows = CSV.read(summary[:output])
      expect(rows.first).to eq(%w[name age city])
      expect(summary[:rows_read]).to eq(7)
    end
  end

  context "with a missing file" do
    let(:file) { File.join(@tmpdir, "nope.csv") }

    it "raises a PathError" do
      expect { cleaner.run }.to raise_error(SjaToolkit::PathError, /not found/i)
    end
  end

  context "with malformed CSV" do
    let(:file) { write_file("bad.csv", "a,b\n\"unterminated,c\n") }

    it "raises a ParseError" do
      expect { cleaner.run }.to raise_error(SjaToolkit::ParseError, /parse/i)
    end
  end
end
