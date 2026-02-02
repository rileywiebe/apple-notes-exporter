# Apple Notes Exporter

Ruby CLI tool for exporting Apple Notes to Markdown.

## Architecture

- `bin/apple-notes-exporter` - CLI entrypoint
- `lib/apple_notes_exporter/cli.rb` - Thor CLI commands (folders, export)
- `lib/apple_notes_exporter/notes_bridge.rb` - AppleScript integration
- `lib/apple_notes_exporter/markdown_converter.rb` - HTML to Markdown conversion

## Key Implementation Details

### AppleScript Integration

Notes are accessed via `osascript`. The bridge uses custom delimiters (`<<<RECORD>>>` and `<<<FIELD>>>`) to parse multi-field responses reliably since note bodies can contain commas and other characters.

### Date Parsing

AppleScript returns dates in locale-specific formats. The parser uses Ruby's `Time.parse` which handles most formats.

### Folder Matching

Folders are matched by exact name. The AppleScript output is a flat comma-separated list where folder IDs start with `x-coredata://`.

## Commands

```bash
bundle exec bin/apple-notes-exporter folders   # List folders
bundle exec bin/apple-notes-exporter export    # Export notes
bundle exec bin/apple-notes-exporter help      # Show help
```

## Dependencies

- `thor` - CLI framework
- `reverse_markdown` - HTML to Markdown conversion
