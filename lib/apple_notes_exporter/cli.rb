# frozen_string_literal: true

require 'thor'
require 'fileutils'
require 'time'
require_relative '../apple_notes_exporter'

module AppleNotesExporter
  class CLI < Thor
    desc 'folders', 'List all Notes folders'
    def folders
      folders = NotesBridge.list_folders

      if folders.empty?
        puts 'No folders found.'
        return
      end

      puts 'Apple Notes Folders:'
      puts '-' * 40
      folders.each do |folder|
        puts "  #{folder[:name]}"
      end
    end

    desc 'export', 'Export notes to Markdown files'
    option :folder, type: :string, aliases: '-f', desc: 'Filter by folder name'
    option :from, type: :string, desc: 'Filter notes created on or after this date (YYYY-MM-DD)'
    option :to, type: :string, desc: 'Filter notes created on or before this date (YYYY-MM-DD)'
    option :output, type: :string, aliases: '-o', default: './export', desc: 'Output directory'
    option :combine, type: :boolean, aliases: '-c', default: false, desc: 'Combine all notes into a single file'
    option :combine_filename, type: :string, default: 'combined_notes.md', desc: 'Filename for combined output'
    option :no_images, type: :boolean, default: false, desc: 'Exclude images from exported markdown'
    def export
      from_date = parse_date_option(options[:from], 'from')
      to_date = parse_date_option(options[:to], 'to')

      puts "Fetching notes#{" from folder '#{options[:folder]}'" if options[:folder]}..."

      notes = NotesBridge.get_notes(folder_name: options[:folder])

      if notes.empty?
        puts 'No notes found.'
        return
      end

      # Filter by date range
      notes = filter_by_date(notes, from_date, to_date)

      if notes.empty?
        puts 'No notes found matching the date criteria.'
        return
      end

      # Sort by created date (oldest first)
      notes = notes.sort_by { |n| n[:created_at] || Time.at(0) }

      puts "Found #{notes.length} note(s)."

      # Create output directory
      FileUtils.mkdir_p(options[:output])

      if options[:combine]
        export_combined(notes, options[:output], options[:combine_filename], options[:no_images])
      else
        export_individual(notes, options[:output], options[:no_images])
      end

      puts 'Export complete!'
    end

    desc 'version', 'Show version'
    def version
      puts "apple-notes-exporter v#{VERSION}"
    end

    default_task :help

    private

    def parse_date_option(date_str, name)
      return nil if date_str.nil? || date_str.empty?

      begin
        Time.parse(date_str)
      rescue ArgumentError
        puts "Error: Invalid #{name} date format. Use YYYY-MM-DD."
        exit 1
      end
    end

    def filter_by_date(notes, from_date, to_date)
      notes.select do |note|
        created = note[:created_at]
        next false if created.nil?

        passes_from = from_date.nil? || created >= from_date
        passes_to = to_date.nil? || created <= to_date + ((24 * 60 * 60) - 1) # End of day

        passes_from && passes_to
      end
    end

    def export_individual(notes, output_dir, strip_images)
      notes.each_with_index do |note, index|
        filename = build_filename(note, index)
        filepath = File.join(output_dir, filename)

        markdown = build_note_markdown(note, strip_images: strip_images)

        File.write(filepath, markdown)
        puts "  Exported: #{filename}"
      end
    end

    def export_combined(notes, output_dir, filename, strip_images)
      # Prevent path traversal - strip any directory components
      filename = File.basename(filename)
      filepath = File.join(output_dir, filename)

      combined = notes.map do |note|
        build_note_markdown(note, include_metadata: true, strip_images: strip_images)
      end.join("\n\n---\n\n")

      File.write(filepath, combined)
      puts "  Exported: #{filename} (#{notes.length} notes)"
    end

    def build_filename(note, index)
      base = if note[:name] && !note[:name].empty?
               MarkdownConverter.sanitize_filename(note[:name])
             else
               "note_#{index + 1}"
             end

      # Add date prefix for sorting
      if note[:created_at]
        date_prefix = note[:created_at].strftime('%Y%m%d')
        "#{date_prefix}_#{base}.md"
      else
        "#{base}.md"
      end
    end

    def build_note_markdown(note, include_metadata: false, strip_images: false)
      markdown = MarkdownConverter.convert(note[:body], title: note[:name], strip_images: strip_images)

      if include_metadata && note[:created_at]
        metadata = "\n\n_Created: #{note[:created_at].strftime('%Y-%m-%d %H:%M')}_"
        markdown += metadata
      end

      markdown
    end
  end
end
