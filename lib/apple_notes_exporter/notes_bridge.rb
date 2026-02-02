# frozen_string_literal: true

require 'English'

module AppleNotesExporter
  class NotesBridge
    def self.list_folders
      script = <<~APPLESCRIPT
        tell application "Notes"
          set folderList to {}
          repeat with f in folders
            set end of folderList to {name of f, id of f}
          end repeat
          return folderList
        end tell
      APPLESCRIPT

      result = run_applescript(script)
      parse_folder_list(result)
    end

    RECORD_DELIMITER = '<<<RECORD>>>'
    FIELD_DELIMITER = '<<<FIELD>>>'

    def self.get_notes(folder_name: nil)
      script = if folder_name
                 <<~APPLESCRIPT
                   tell application "Notes"
                     set output to ""
                     try
                       set targetFolder to folder "#{escape_for_applescript(folder_name)}"
                       repeat with n in notes of targetFolder
                         set output to output & id of n & "#{FIELD_DELIMITER}"
                         set output to output & name of n & "#{FIELD_DELIMITER}"
                         set output to output & body of n & "#{FIELD_DELIMITER}"
                         set output to output & (creation date of n as string) & "#{FIELD_DELIMITER}"
                         set output to output & (modification date of n as string) & "#{RECORD_DELIMITER}"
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
                       set output to output & id of n & "#{FIELD_DELIMITER}"
                       set output to output & name of n & "#{FIELD_DELIMITER}"
                       set output to output & body of n & "#{FIELD_DELIMITER}"
                       set output to output & (creation date of n as string) & "#{FIELD_DELIMITER}"
                       set output to output & (modification date of n as string) & "#{RECORD_DELIMITER}"
                     end repeat
                     return output
                   end tell
                 APPLESCRIPT
               end

      result = run_applescript(script)
      parse_notes_list(result)
    end

    def self.run_applescript(script)
      escaped_script = script.gsub("'", "'\\''")
      output = `osascript -e '#{escaped_script}' 2>&1`

      raise "AppleScript error: #{output}" unless $CHILD_STATUS.success?

      output.strip
    end

    def self.parse_folder_list(raw_output)
      return [] if raw_output.empty?

      # AppleScript returns flat list: name1, id1, name2, id2, ...
      # IDs contain "x-coredata://" which helps identify boundaries
      folders = []
      parts = raw_output.split(/, (?=x-coredata:)|, (?=[^x])/)

      # Pair up name and id
      i = 0
      while i < parts.length - 1
        name = parts[i].strip
        id = parts[i + 1].strip if parts[i + 1]

        if id&.start_with?('x-coredata://')
          folders << { name: name, id: id }
          i += 2
        else
          i += 1
        end
      end

      folders
    end

    def self.parse_notes_list(raw_output)
      return [] if raw_output.empty?

      notes = []
      records = raw_output.split(RECORD_DELIMITER)

      records.each do |record|
        next if record.strip.empty?

        fields = record.split(FIELD_DELIMITER)
        next unless fields.length >= 5

        notes << {
          id: fields[0].strip,
          name: fields[1].strip,
          body: fields[2],
          created_at: parse_date(fields[3].strip),
          modified_at: parse_date(fields[4].strip)
        }
      end

      notes
    end

    def self.clean_string(str)
      str.to_s.gsub(/\A"|"\z/, '').strip
    end

    def self.parse_date(date_str)
      return nil if date_str.nil? || date_str.empty?

      # AppleScript date format varies by locale, common formats:
      # "Saturday, January 15, 2024 at 10:30:00 AM"
      # "2024-01-15 10:30:00"
      begin
        require 'time'
        Time.parse(date_str)
      rescue ArgumentError
        nil
      end
    end

    def self.escape_for_applescript(str)
      str.to_s.gsub('\\', '\\\\\\\\').gsub('"', '\\"')
    end
  end
end
