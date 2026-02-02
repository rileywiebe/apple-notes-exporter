# Apple Notes Exporter

Ruby CLI tool for exporting Apple Notes to Markdown.

## Architecture

- `bin/apple-notes-exporter` - CLI entrypoint
- `lib/apple_notes_exporter.rb` - Main module, version constant
- `lib/apple_notes_exporter/cli.rb` - Thor CLI commands (folders, export, version)
- `lib/apple_notes_exporter/notes_bridge.rb` - AppleScript integration and parsing
- `lib/apple_notes_exporter/markdown_converter.rb` - HTML to Markdown conversion
- `test/` - Minitest test suite

## Key Implementation Details

### AppleScript Integration

Notes are accessed via `osascript`. The bridge uses custom delimiters (`<<<RECORD>>>` and `<<<FIELD>>>`) to parse multi-field responses reliably since note bodies can contain commas and other characters.

### Date Parsing

AppleScript returns dates in locale-specific formats. The parser uses Ruby's `Time.parse` which handles most formats.

### Security

- Path traversal protection in `export_combined` using `File.basename`
- AppleScript string escaping for folder names

## Commands

```bash
bundle exec bin/apple-notes-exporter folders   # List folders
bundle exec bin/apple-notes-exporter export    # Export notes
bundle exec bin/apple-notes-exporter version   # Show version
bundle exec bin/apple-notes-exporter help      # Show help
```

## Development

### Testing

Always run tests after making changes:

```bash
bundle exec rake test
```

Tests cover parsing logic and markdown conversion. AppleScript integration is not tested (requires macOS Notes app).

### Linting

Run RuboCop before committing:

```bash
bundle exec rubocop
```

### CI

GitHub Actions runs tests and RuboCop on push to main and PRs. See `.github/workflows/ci.yml`.

## Dependencies

- `thor` - CLI framework
- `reverse_markdown` - HTML to Markdown conversion
- `minitest` - Testing (dev)
- `rubocop` - Linting (dev)
