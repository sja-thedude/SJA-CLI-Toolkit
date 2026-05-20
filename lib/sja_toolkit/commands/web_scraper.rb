# frozen_string_literal: true

require "csv"
require "uri"
require "net/http"
require "nokogiri"
require_relative "base"
require_relative "../table"

module SjaToolkit
  module Commands
    # Fetches a webpage and extracts every link, heading, and image into a single
    # tidy CSV. Relative URLs are resolved against the page URL so the output is
    # immediately usable.
    #
    # Output CSV columns: type, tag, text, url
    #
    # Options:
    #   :output  => destination CSV path (default: "scrape_<host>_<timestamp>.csv")
    #   :timeout => request timeout in seconds (default: 15)
    class WebScraper < Base
      DEFAULT_TIMEOUT = 15
      USER_AGENT = "sja-toolkit/#{SjaToolkit::VERSION} (+https://github.com/sja-thedude/SJA-CLI-Toolkit)".freeze

      def initialize(url:, **kwargs)
        super(**kwargs)
        @url = normalize_url(url)
      end

      def run
        ui.banner("Web Scraper")
        ui.info("Fetching: #{@url}")

        document = Nokogiri::HTML(fetch(@url))
        records = extract(document)

        ui.warn("No links, headings, or images found on the page.") if records.empty?

        destination = output_path
        write_csv(destination, records)
        report(destination, records)

        build_summary(destination, records)
      end

      private

      attr_reader :url

      def normalize_url(raw)
        candidate = raw.to_s.strip
        candidate = "https://#{candidate}" unless candidate.match?(%r{\Ahttps?://}i)
        uri = URI.parse(candidate)
        raise UsageError, "That doesn't look like a valid web address: #{raw}" unless uri.is_a?(URI::HTTP) && uri.host

        uri.to_s
      rescue URI::InvalidURIError
        raise UsageError, "That doesn't look like a valid web address: #{raw}"
      end

      def fetch(target)
        uri = URI.parse(target)
        response = request_with_redirects(uri)
        unless response.is_a?(Net::HTTPSuccess)
          raise NetworkError, "Request failed: #{response.code} #{response.message}"
        end

        response.body
      rescue SocketError
        raise NetworkError, "Could not reach #{uri&.host || target}. Check the URL and your connection."
      rescue Net::OpenTimeout, Net::ReadTimeout
        raise NetworkError, "Request to #{target} timed out after #{timeout}s."
      end

      def request_with_redirects(uri, limit = 5)
        raise NetworkError, "Too many redirects while fetching #{@url}." if limit.zero?

        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = (uri.scheme == "https")
        http.open_timeout = timeout
        http.read_timeout = timeout

        request = Net::HTTP::Get.new(uri)
        request["User-Agent"] = USER_AGENT
        response = http.request(request)

        if response.is_a?(Net::HTTPRedirection) && response["location"]
          redirect = URI.join(uri.to_s, response["location"])
          return request_with_redirects(redirect, limit - 1)
        end

        response
      end

      def extract(document)
        records = []
        elements = document.css("a[href], h1, h2, h3, h4, h5, h6, img[src]")
        bar = ui.progress_bar("Extracting", elements.length)

        elements.each do |node|
          bar.increment
          record = record_for(node)
          records << record if record
        end
        records
      end

      def record_for(node)
        case node.name
        when "a"
          href = absolute(node["href"])
          return nil unless href

          { type: "link", tag: "a", text: clean_text(node.text), url: href }
        when "img"
          src = absolute(node["src"])
          return nil unless src

          { type: "image", tag: "img", text: clean_text(node["alt"]), url: src }
        else # h1..h6
          { type: "heading", tag: node.name, text: clean_text(node.text), url: "" }
        end
      end

      def absolute(href)
        return nil if href.nil? || href.strip.empty?
        return nil if href.start_with?("javascript:", "mailto:", "tel:", "#")

        URI.join(@url, href.strip).to_s
      rescue URI::InvalidURIError, ArgumentError
        nil
      end

      def clean_text(text)
        text.to_s.gsub(/\s+/, " ").strip
      end

      def write_csv(destination, records)
        CSV.open(destination, "w") do |csv|
          csv << %w[type tag text url]
          records.each { |r| csv << [r[:type], r[:tag], r[:text], r[:url]] }
        end
      end

      def report(destination, records)
        counts = records.group_by { |r| r[:type] }.transform_values(&:size)
        ui.blank
        ui.success("Scraped #{records.length} #{records.length == 1 ? 'element' : 'elements'} → #{destination}")

        table = Table.new(
          headings: %w[Type Count],
          rows: [
            ["Links", counts.fetch("link", 0)],
            ["Headings", counts.fetch("heading", 0)],
            ["Images", counts.fetch("image", 0)]
          ]
        )
        ui.say(ui.paint(table.render, :cyan))
      end

      def build_summary(destination, records)
        counts = records.group_by { |r| r[:type] }.transform_values(&:size)
        {
          output: destination,
          total: records.length,
          links: counts.fetch("link", 0),
          headings: counts.fetch("heading", 0),
          images: counts.fetch("image", 0)
        }
      end

      def output_path
        return File.expand_path(options[:output]) if options[:output]

        host = URI.parse(@url).host.to_s.gsub(/[^a-z0-9.-]/i, "_")
        timestamp = Time.now.strftime("%Y%m%d_%H%M%S")
        File.join(Dir.pwd, "scrape_#{host}_#{timestamp}.csv")
      end

      def timeout
        value = options.fetch(:timeout, DEFAULT_TIMEOUT).to_i
        value.positive? ? value : DEFAULT_TIMEOUT
      end
    end
  end
end
