# frozen_string_literal: true

RSpec.describe SjaToolkit::Table do
  it "renders an aligned table with headings and rows" do
    output = described_class.new(
      headings: %w[Name Age],
      rows: [%w[Alice 30], %w[Bob 5]]
    ).render

    lines = output.split("\n")
    expect(lines.first).to start_with("┌")
    expect(lines.last).to start_with("└")
    expect(output).to include("│ Name  │ Age │")
    expect(output).to include("│ Alice │ 30  │")
  end

  it "widens a column to fit its longest cell" do
    output = described_class.new(
      headings: %w[X],
      rows: [["a-very-long-value"]]
    ).render

    expect(output).to include("a-very-long-value")
  end
end
