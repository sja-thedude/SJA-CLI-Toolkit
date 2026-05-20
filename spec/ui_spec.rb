# frozen_string_literal: true

RSpec.describe SjaToolkit::UI do
  let(:out) { StringIO.new }

  context "with color disabled" do
    subject(:ui) { described_class.new(out: out, color: false) }

    it "writes plain, un-colorized messages" do
      ui.success("done")
      expect(out.string).to include("done")
      expect(out.string).not_to include("\e[")
    end

    it "reports color? as false" do
      expect(ui.color?).to be(false)
    end

    it "leaves text untouched when painting" do
      expect(ui.paint("hello", :red)).to eq("hello")
    end
  end

  context "with color enabled" do
    subject(:ui) { described_class.new(out: out, color: true) }

    it "wraps painted text in ANSI escape codes" do
      expect(ui.paint("hello", :red)).to include("\e[")
    end
  end

  it "disables color when NO_COLOR is set" do
    original = ENV.fetch("NO_COLOR", nil)
    ENV["NO_COLOR"] = "1"
    expect(described_class.new(out: out).color?).to be(false)
  ensure
    original.nil? ? ENV.delete("NO_COLOR") : ENV["NO_COLOR"] = original
  end
end
