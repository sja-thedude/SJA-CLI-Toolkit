# frozen_string_literal: true

RSpec.describe SjaToolkit::Commands::Stats do
  subject(:stats) { described_class.new(file: file, options: options, ui: silent_ui) }

  let(:options) { {} }
  let(:csv) do
    <<~CSV
      name,age,score,active,joined
      Alice,30,9.5,true,2021-01-15
      Bob,25,8.0,false,2020-06-30
      Carol,,7.5,true,2019-03-01
      Dave,40,,yes,2022-12-25
    CSV
  end
  let(:file) { write_file("people.csv", csv) }

  it "counts rows and columns" do
    summary = stats.run
    expect(summary[:rows]).to eq(4)
    expect(summary[:columns]).to eq(5)
  end

  it "counts missing values per column and overall" do
    summary = stats.run
    age = summary[:column_stats].find { |c| c[:name] == "age" }
    score = summary[:column_stats].find { |c| c[:name] == "score" }

    expect(age[:missing]).to eq(1)
    expect(score[:missing]).to eq(1)
    expect(summary[:total_missing]).to eq(2)
  end

  it "infers data types per column" do
    by_name = stats.run[:column_stats].to_h { |c| [c[:name], c[:type]] }

    expect(by_name["name"]).to eq("string")
    expect(by_name["age"]).to eq("integer")
    expect(by_name["score"]).to eq("float")
    expect(by_name["active"]).to eq("boolean")
    expect(by_name["joined"]).to eq("date")
  end

  it "computes numeric summaries for numeric columns" do
    age = stats.run[:column_stats].find { |c| c[:name] == "age" }
    expect(age[:summary][:min]).to eq(25)
    expect(age[:summary][:max]).to eq(40)
    expect(age[:summary][:mean]).to be_within(0.01).of(31.6667)
  end

  it "counts unique values" do
    name = stats.run[:column_stats].find { |c| c[:name] == "name" }
    expect(name[:unique]).to eq(4)
  end

  context "with --no-header" do
    let(:options) { { no_header: true } }

    it "auto-names columns and counts every row as data" do
      summary = stats.run
      expect(summary[:rows]).to eq(5)
      expect(summary[:column_stats].map { |c| c[:name] }).to start_with("column_1")
    end
  end

  context "with an empty file" do
    let(:file) { write_file("empty.csv", "") }

    it "raises a ParseError" do
      expect { stats.run }.to raise_error(SjaToolkit::ParseError, /empty/i)
    end
  end

  context "with a missing file" do
    let(:file) { File.join(@tmpdir, "nope.csv") }

    it "raises a PathError" do
      expect { stats.run }.to raise_error(SjaToolkit::PathError, /not found/i)
    end
  end
end
