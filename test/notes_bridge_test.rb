# frozen_string_literal: true

require_relative 'test_helper'

class NotesBridgeTest < Minitest::Test
  def test_parse_folder_list_returns_empty_array_for_empty_input
    result = AppleNotesExporter::NotesBridge.parse_folder_list('')
    assert_equal [], result
  end

  def test_parse_folder_list_parses_single_folder
    input = 'Work<<<RECORD>>>'
    result = AppleNotesExporter::NotesBridge.parse_folder_list(input)

    assert_equal 1, result.length
    assert_equal 'Work', result[0][:name]
  end

  def test_parse_folder_list_parses_multiple_folders
    input = 'Work<<<RECORD>>>Personal<<<RECORD>>>Projects<<<RECORD>>>'
    result = AppleNotesExporter::NotesBridge.parse_folder_list(input)

    assert_equal 3, result.length
    assert_equal 'Work', result[0][:name]
    assert_equal 'Personal', result[1][:name]
    assert_equal 'Projects', result[2][:name]
  end

  def test_parse_folder_list_handles_folders_with_special_characters
    input = 'Work & Play<<<RECORD>>>Notes (Personal)<<<RECORD>>>'
    result = AppleNotesExporter::NotesBridge.parse_folder_list(input)

    assert_equal 2, result.length
    assert_equal 'Work & Play', result[0][:name]
    assert_equal 'Notes (Personal)', result[1][:name]
  end

  def test_parse_notes_list_returns_empty_array_for_empty_input
    result = AppleNotesExporter::NotesBridge.parse_notes_list('')
    assert_equal [], result
  end

  def test_parse_notes_list_parses_single_note
    input = 'My Note<<<FIELD>>>Hello World<<<FIELD>>>Saturday, January 15, 2024 at 10:30:00 AM<<<RECORD>>>'
    result = AppleNotesExporter::NotesBridge.parse_notes_list(input)

    assert_equal 1, result.length
    assert_equal 'My Note', result[0][:name]
    assert_equal 'Hello World', result[0][:body]
    assert_instance_of Time, result[0][:created_at]
  end

  def test_parse_notes_list_parses_multiple_notes
    input = 'Note 1<<<FIELD>>>Body 1<<<FIELD>>>January 1, 2024<<<RECORD>>>' \
            'Note 2<<<FIELD>>>Body 2<<<FIELD>>>January 2, 2024<<<RECORD>>>'
    result = AppleNotesExporter::NotesBridge.parse_notes_list(input)

    assert_equal 2, result.length
    assert_equal 'Note 1', result[0][:name]
    assert_equal 'Note 2', result[1][:name]
  end

  def test_parse_notes_list_handles_body_with_delimiters_in_content
    # Body contains commas and other characters
    input = 'Shopping List<<<FIELD>>>Apples, Oranges, Bananas<<<FIELD>>>January 1, 2024<<<RECORD>>>'
    result = AppleNotesExporter::NotesBridge.parse_notes_list(input)

    assert_equal 1, result.length
    assert_equal 'Apples, Oranges, Bananas', result[0][:body]
  end

  def test_parse_notes_list_skips_incomplete_records
    input = 'Complete<<<FIELD>>>Body<<<FIELD>>>January 1, 2024<<<RECORD>>>' \
            'Incomplete<<<FIELD>>><<<RECORD>>>'
    result = AppleNotesExporter::NotesBridge.parse_notes_list(input)

    assert_equal 1, result.length
    assert_equal 'Complete', result[0][:name]
  end

  def test_parse_date_handles_applescript_format
    result = AppleNotesExporter::NotesBridge.parse_date('Saturday, January 15, 2024 at 10:30:00 AM')

    assert_instance_of Time, result
    assert_equal 2024, result.year
    assert_equal 1, result.month
    assert_equal 15, result.day
  end

  def test_parse_date_handles_iso_format
    result = AppleNotesExporter::NotesBridge.parse_date('2024-01-15 10:30:00')

    assert_instance_of Time, result
    assert_equal 2024, result.year
    assert_equal 1, result.month
    assert_equal 15, result.day
  end

  def test_parse_date_returns_nil_for_invalid_date
    result = AppleNotesExporter::NotesBridge.parse_date('not a date')
    assert_nil result
  end

  def test_parse_date_returns_nil_for_empty_string
    assert_nil AppleNotesExporter::NotesBridge.parse_date('')
    assert_nil AppleNotesExporter::NotesBridge.parse_date(nil)
  end

  def test_escape_for_applescript_escapes_quotes
    result = AppleNotesExporter::NotesBridge.escape_for_applescript('Hello "World"')
    assert_equal 'Hello \\"World\\"', result
  end

  def test_escape_for_applescript_escapes_backslashes
    # Single backslash becomes double-escaped for AppleScript
    result = AppleNotesExporter::NotesBridge.escape_for_applescript('Path\\to\\file')
    assert_equal 'Path\\\\to\\\\file', result
  end

  def test_escape_for_applescript_handles_nil
    result = AppleNotesExporter::NotesBridge.escape_for_applescript(nil)
    assert_equal '', result
  end
end
