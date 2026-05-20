# frozen_string_literal: true

require "csv"

RSpec.describe SjaToolkit::Commands::WebScraper do
  subject(:scraper) do
    described_class.new(url: url, options: { output: output }, ui: silent_ui)
  end

  let(:url) { "https://example.com/page" }
  let(:output) { File.join(@tmpdir, "scrape.csv") }
  let(:html) do
    <<~HTML
      <html><body>
        <h1>Main Title</h1>
        <h2>Subtitle</h2>
        <a href="/about">About Us</a>
        <a href="https://other.com/x">External</a>
        <a href="mailto:hi@example.com">Email</a>
        <a href="#section">Jump</a>
        <a href="javascript:void(0)">Noop</a>
        <img src="/img/logo.png" alt="Logo">
        <img src="https://cdn.example.com/a.jpg" alt="">
      </body></html>
    HTML
  end

  before do
    stub_request(:get, "https://example.com/page")
      .to_return(status: 200, body: html, headers: { "Content-Type" => "text/html" })
  end

  it "extracts links, headings, and images into a CSV" do
    summary = scraper.run
    rows = CSV.read(summary[:output])

    expect(rows.first).to eq(%w[type tag text url])
    expect(summary[:links]).to eq(2) # mailto, #, and javascript links are skipped
    expect(summary[:headings]).to eq(2)
    expect(summary[:images]).to eq(2)
    expect(summary[:total]).to eq(6)
  end

  it "resolves relative URLs to absolute ones" do
    summary = scraper.run
    rows = CSV.read(summary[:output], headers: true)

    links = rows.select { |r| r["type"] == "link" }.map { |r| r["url"] }
    images = rows.select { |r| r["type"] == "image" }.map { |r| r["url"] }

    expect(links).to include("https://example.com/about", "https://other.com/x")
    expect(images).to include("https://example.com/img/logo.png", "https://cdn.example.com/a.jpg")
  end

  it "prepends a scheme to bare hostnames" do
    stub_request(:get, "https://example.com/").to_return(status: 200, body: "<h1>Hi</h1>")
    cmd = described_class.new(url: "example.com", options: { output: output }, ui: silent_ui)
    expect { cmd.run }.not_to raise_error
  end

  context "when the server returns an error status" do
    before do
      stub_request(:get, "https://example.com/page").to_return(status: 404, body: "nope")
    end

    it "raises a NetworkError" do
      expect { scraper.run }.to raise_error(SjaToolkit::NetworkError, /404/)
    end
  end

  context "when the host cannot be reached" do
    before do
      stub_request(:get, "https://example.com/page").to_raise(SocketError)
    end

    it "raises a NetworkError" do
      expect { scraper.run }.to raise_error(SjaToolkit::NetworkError, /reach/i)
    end
  end

  context "with an obviously invalid URL" do
    it "raises a UsageError" do
      expect do
        described_class.new(url: "not a url", options: {}, ui: silent_ui)
      end.to raise_error(SjaToolkit::UsageError, /valid web address/i)
    end
  end
end
