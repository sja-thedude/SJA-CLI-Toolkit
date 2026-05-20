# frozen_string_literal: true

require "fileutils"
require_relative "base"

module SjaToolkit
  module Commands
    # Sorts the files in a directory into category sub-folders based on their
    # extension (Images, Documents, Videos, Code, Archives, Audio, Other).
    #
    # Options:
    #   :recursive => also organize files in nested directories
    #   :dry_run   => report what *would* happen without touching the disk
    #   :copy      => copy files instead of moving them
    class FileOrganizer < Base
      # Extension => category map. Edit this single table to teach the organizer
      # about new file types.
      CATEGORIES = {
        "Images" => %w[jpg jpeg png gif bmp svg webp tiff tif ico heic raw psd],
        "Documents" => %w[pdf doc docx txt md rtf odt xls xlsx ppt pptx csv tsv epub pages key numbers],
        "Videos" => %w[mp4 mkv mov avi wmv flv webm m4v mpg mpeg 3gp],
        "Audio" => %w[mp3 wav flac aac ogg m4a wma aiff opus],
        "Code" => %w[rb py js ts jsx tsx java c cpp cc h hpp go rs php html htm css scss sass
                     sh bash zsh json xml yml yaml sql swift kt kts dart lua pl r vue],
        "Archives" => %w[zip tar gz tgz rar 7z bz2 xz zst iso dmg]
      }.freeze

      OTHER = "Other"

      def initialize(path:, **kwargs)
        super(**kwargs)
        @path = File.expand_path(path)
        @stats = Hash.new(0)
      end

      def run
        assert_directory!(@path)
        ui.banner("File Organizer")
        ui.info("Target directory: #{@path}")
        ui.warn("Dry run — no files will be moved.") if dry_run?

        files = collect_files
        if files.empty?
          ui.warn("No files to organize in this directory.")
          return summary_stats
        end

        organize(files)
        report
        summary_stats
      end

      private

      attr_reader :path

      def organize(files)
        bar = ui.progress_bar("Organizing", files.length)
        files.each do |file|
          category = category_for(file)
          place(file, category)
          @stats[category] += 1
          bar.increment
        end
      end

      def collect_files
        pattern = recursive? ? File.join(@path, "**", "*") : File.join(@path, "*")
        category_dirs = CATEGORIES.keys + [OTHER]

        Dir.glob(pattern).select do |entry|
          next false unless File.file?(entry)

          # Never re-organize files that already live inside a category folder.
          relative = entry.sub("#{@path}/", "")
          category_dirs.none? { |dir| relative.start_with?("#{dir}/") }
        end
      end

      def category_for(file)
        ext = File.extname(file).delete(".").downcase
        return OTHER if ext.empty?

        CATEGORIES.each { |category, exts| return category if exts.include?(ext) }
        OTHER
      end

      def place(file, category)
        destination_dir = File.join(@path, category)
        destination = File.join(destination_dir, File.basename(file))
        destination = deduplicate(destination)

        return if dry_run?

        FileUtils.mkdir_p(destination_dir)
        if copy?
          FileUtils.cp(file, destination)
        else
          FileUtils.mv(file, destination)
        end
      end

      # Avoid clobbering an existing file with the same name: report.txt becomes
      # report (1).txt, report (2).txt, ...
      def deduplicate(destination)
        return destination unless File.exist?(destination)

        dir = File.dirname(destination)
        ext = File.extname(destination)
        base = File.basename(destination, ext)
        counter = 1
        loop do
          candidate = File.join(dir, "#{base} (#{counter})#{ext}")
          return candidate unless File.exist?(candidate)

          counter += 1
        end
      end

      def report
        ui.blank
        verb = dry_run? ? "Would sort" : "Sorted"
        total = @stats.values.sum
        files = pluralize(total, "file")
        categories = pluralize(@stats.size, "category", "categories")
        ui.success("#{verb} #{total} #{files} into #{@stats.size} #{categories}.")
        @stats.sort_by { |_, count| -count }.each do |category, count|
          ui.item(category, count)
        end
      end

      def summary_stats
        { moved: @stats.dup, total: @stats.values.sum, dry_run: dry_run? }
      end

      def pluralize(count, singular, plural = nil)
        return singular if count == 1

        plural || "#{singular}s"
      end

      def dry_run? = options.fetch(:dry_run, false)
      def recursive? = options.fetch(:recursive, false)
      def copy? = options.fetch(:copy, false)
    end
  end
end
