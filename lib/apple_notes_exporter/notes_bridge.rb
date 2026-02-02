# frozen_string_literal: true

require 'English'
require 'time'

module AppleNotesExporter
  class NotesBridge
    RECORD_DELIMITER = '<<<RECORD>>>'
    FIELD_DELIMITER = '<<<FIELD>>>'

    def self.list_folders
      script = <<~APPLESCRIPT
        tell application "Notes"
          set output to ""
          repeat with f in folders
            set output to output & name of f & "#{RECORD_DELIMITER}"
          end repeat
          return output
        end tell
      APPLESCRIPT

      result = run_applescript(script)
      parse_folder_list(result)
    end

    def self.get_notes(folder_name: nil)
      script = build_notes_script(folder_name)
      result = run_applescript(script)
      parse_notes_list(result)
    end

    def self.build_notes_script(folder_name)
      if folder_name
        <<~APPLESCRIPT
          tell application "Notes"
            set output to ""
            try
              repeat with n in notes of folder "#{escape_for_applescript(folder_name)}"
                set output to output & name of n & "#{FIELD_DELIMITER}"
                set output to output & body of n & "#{FIELD_DELIMITER}"
                set output to output & (creation date of n as string) & "#{RECORD_DELIMITER}"
              end repeat
            end try
            return output
          end tell
        APPLESCRIPT
      else
        <<~APPLESCRIPT
          tell application "Notes"
            set output to ""
            repeat with n in every note
              set output to output & name of n & "#{FIELD_DELIMITER}"
              set output to output & body of n & "#{FIELD_DELIMITER}"
              set output to output & (creation date of n as string) & "#{RECORD_DELIMITER}"
            end repeat
            return output
          end tell
        APPLESCRIPT
      end
    end

    def self.run_applescript(script)
      escaped_script = script.gsub("'", "'\\''")
      output = `osascript -e '#{escaped_script}' 2>&1`

      raise "AppleScript error: #{output}" unless $CHILD_STATUS.success?

      output.strip
    end

    def self.parse_folder_list(raw_output)
      return [] if raw_output.empty?

      raw_output.split(RECORD_DELIMITER).filter_map do |name|
        name = name.strip
        { name: name } unless name.empty?
      end
    end

    def self.parse_notes_list(raw_output)
      return [] if raw_output.empty?

      notes = []
      records = raw_output.split(RECORD_DELIMITER)

      records.each do |record|
        next if record.strip.empty?

        fields = record.split(FIELD_DELIMITER)
        next unless fields.length >= 3

        notes << {
          name: fields[0].strip,
          body: fields[1],
          created_at: parse_date(fields[2].strip)
        }
      end

      notes
    end

    def self.parse_date(date_str)
      return nil if date_str.nil? || date_str.empty?

      # AppleScript date format varies by locale, common formats:
      # "Saturday, January 15, 2024 at 10:30:00 AM"
      # "2024-01-15 10:30:00"
      Time.parse(date_str)
    rescue ArgumentError
      nil
    end

    def self.escape_for_applescript(str)
      str.to_s.gsub('\\', '\\\\\\\\').gsub('"', '\\"')
    end
  end
end
