# frozen_string_literal: true

RSpec.describe SjaToolkit::Commands::FileOrganizer do
  subject(:organizer) { described_class.new(path: dir, options: options, ui: silent_ui) }

  let(:options) { {} }
  let(:dir) { File.join(@tmpdir, "inbox") }

  context "with a populated directory" do
    before do
      FileUtils.mkdir_p(dir)
      %w[photo.jpg report.pdf clip.mp4 song.mp3 script.rb bundle.zip nofile].each do |name|
        FileUtils.touch(File.join(dir, name))
      end
    end

    it "sorts files into category folders by extension" do
      organizer.run

      expect(File).to exist(File.join(dir, "Images", "photo.jpg"))
      expect(File).to exist(File.join(dir, "Documents", "report.pdf"))
      expect(File).to exist(File.join(dir, "Videos", "clip.mp4"))
      expect(File).to exist(File.join(dir, "Audio", "song.mp3"))
      expect(File).to exist(File.join(dir, "Code", "script.rb"))
      expect(File).to exist(File.join(dir, "Archives", "bundle.zip"))
    end

    it "files extension-less files under Other" do
      organizer.run
      expect(File).to exist(File.join(dir, "Other", "nofile"))
    end

    it "returns a summary of what it moved" do
      summary = organizer.run

      expect(summary[:total]).to eq(7)
      expect(summary[:moved]["Images"]).to eq(1)
      expect(summary[:dry_run]).to be(false)
    end

    context "with --dry-run" do
      let(:options) { { dry_run: true } }

      it "reports moves without touching the filesystem" do
        summary = organizer.run

        expect(summary[:dry_run]).to be(true)
        expect(summary[:total]).to eq(7)
        expect(File).to exist(File.join(dir, "photo.jpg"))
        expect(File).not_to exist(File.join(dir, "Images", "photo.jpg"))
      end
    end

    context "with --copy" do
      let(:options) { { copy: true } }

      it "keeps the originals in place" do
        organizer.run

        expect(File).to exist(File.join(dir, "photo.jpg"))
        expect(File).to exist(File.join(dir, "Images", "photo.jpg"))
      end
    end
  end

  context "when a destination file already exists" do
    before do
      FileUtils.mkdir_p(File.join(dir, "Images"))
      FileUtils.touch(File.join(dir, "photo.jpg"))
      File.write(File.join(dir, "Images", "photo.jpg"), "existing")
    end

    it "renames the incoming file instead of overwriting it" do
      organizer.run

      expect(File).to exist(File.join(dir, "Images", "photo (1).jpg"))
      expect(File.read(File.join(dir, "Images", "photo.jpg"))).to eq("existing")
    end
  end

  context "with a non-existent path" do
    let(:dir) { File.join(@tmpdir, "missing") }

    it "raises a PathError" do
      expect { organizer.run }.to raise_error(SjaToolkit::PathError, /not found/i)
    end
  end

  context "when given a file instead of a directory" do
    let(:dir) { write_file("a.txt", "hello") }

    it "raises a PathError" do
      expect { organizer.run }.to raise_error(SjaToolkit::PathError, /directory/i)
    end
  end
end
