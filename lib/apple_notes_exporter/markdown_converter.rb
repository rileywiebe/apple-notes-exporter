# frozen_string_literal: true

require 'reverse_markdown'

module AppleNotesExporter
  class MarkdownConverter
    def self.convert(html_content, title: nil, strip_images: false)
      return '' if html_content.nil? || html_content.empty?

      # Configure ReverseMarkdown for Apple Notes HTML
      markdown = ReverseMarkdown.convert(
        html_content,
        unknown_tags: :bypass,
        github_flavored: true
      )

      # Clean up the markdown
      markdown = cleanup_markdown(markdown)

      # Remove images if requested
      markdown = remove_images(markdown) if strip_images

      # Add title if provided
      markdown = "# #{title}\n\n#{markdown}" if title && !title.empty?

      markdown
    end

    def self.cleanup_markdown(markdown)
      markdown
        .gsub(/[\u2028\u2029]/, "\n")      # Normalize Unicode line/paragraph separators
        .gsub(/\n{3,}/, "\n\n")            # Remove excessive newlines
        .gsub(/[ \t]+$/, '')               # Remove trailing whitespace
        .gsub(/^\s+$/, '')                 # Remove lines with only whitespace
        .strip
    end

    def self.remove_images(markdown)
      markdown
        .gsub(/!\[[^\]]*\]\([^)]*\)/, '')  # Remove ![alt](url) images
        .gsub(/\n{3,}/, "\n\n")            # Clean up leftover blank lines
        .strip
    end

    def self.sanitize_filename(name)
      name
        .gsub(%r{[/\\:*?"<>|]}, '_') # Replace invalid filename chars
        .gsub(/\s+/, '_')                  # Replace spaces with underscores
        .gsub(/_+/, '_')                   # Collapse multiple underscores
        .gsub(/\A_|_\z/, '')               # Remove leading/trailing underscores
        .slice(0, 200)                     # Limit filename length
    end
  end
end
