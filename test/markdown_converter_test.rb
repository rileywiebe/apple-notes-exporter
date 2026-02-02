# frozen_string_literal: true

require_relative 'test_helper'

class MarkdownConverterTest < Minitest::Test
  def test_convert_returns_empty_string_for_nil
    assert_equal '', AppleNotesExporter::MarkdownConverter.convert(nil)
  end

  def test_convert_returns_empty_string_for_empty_input
    assert_equal '', AppleNotesExporter::MarkdownConverter.convert('')
  end

  def test_convert_converts_simple_html
    html = '<p>Hello World</p>'
    result = AppleNotesExporter::MarkdownConverter.convert(html)

    assert_includes result, 'Hello World'
  end

  def test_convert_adds_title_when_provided
    html = '<p>Content</p>'
    result = AppleNotesExporter::MarkdownConverter.convert(html, title: 'My Title')

    assert result.start_with?('# My Title')
    assert_includes result, 'Content'
  end

  def test_convert_does_not_add_title_when_empty
    html = '<p>Content</p>'
    result = AppleNotesExporter::MarkdownConverter.convert(html, title: '')

    refute result.start_with?('#')
  end

  def test_cleanup_markdown_normalizes_unicode_line_separators
    # U+2028 is Line Separator, U+2029 is Paragraph Separator
    markdown = "Line one\u2028Line two\u2029Line three"
    result = AppleNotesExporter::MarkdownConverter.cleanup_markdown(markdown)

    assert_equal "Line one\nLine two\nLine three", result
  end

  def test_cleanup_markdown_removes_excessive_newlines
    markdown = "Line one\n\n\n\n\nLine two"
    result = AppleNotesExporter::MarkdownConverter.cleanup_markdown(markdown)

    assert_equal "Line one\n\nLine two", result
  end

  def test_cleanup_markdown_removes_trailing_whitespace
    markdown = "Line one   \nLine two\t\t"
    result = AppleNotesExporter::MarkdownConverter.cleanup_markdown(markdown)

    assert_equal "Line one\nLine two", result
  end

  def test_cleanup_markdown_removes_whitespace_only_lines
    markdown = "Line one\n   \nLine two"
    result = AppleNotesExporter::MarkdownConverter.cleanup_markdown(markdown)

    assert_equal "Line one\n\nLine two", result
  end

  def test_sanitize_filename_replaces_invalid_characters
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file/name')
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file\\name')
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file:name')
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file*name')
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file?name')
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file"name')
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file<name')
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file>name')
    assert_equal 'file_name', AppleNotesExporter::MarkdownConverter.sanitize_filename('file|name')
  end

  def test_sanitize_filename_replaces_spaces_with_underscores
    result = AppleNotesExporter::MarkdownConverter.sanitize_filename('my file name')
    assert_equal 'my_file_name', result
  end

  def test_sanitize_filename_collapses_multiple_underscores
    result = AppleNotesExporter::MarkdownConverter.sanitize_filename('file___name')
    assert_equal 'file_name', result
  end

  def test_sanitize_filename_removes_leading_and_trailing_underscores
    result = AppleNotesExporter::MarkdownConverter.sanitize_filename('_file_name_')
    assert_equal 'file_name', result
  end

  def test_sanitize_filename_truncates_long_names
    long_name = 'a' * 250
    result = AppleNotesExporter::MarkdownConverter.sanitize_filename(long_name)

    assert_equal 200, result.length
  end

  def test_sanitize_filename_handles_complex_names
    result = AppleNotesExporter::MarkdownConverter.sanitize_filename('  My "Special" File: Part 1/2  ')
    assert_equal 'My_Special_File_Part_1_2', result
  end

  def test_remove_images_strips_markdown_images
    markdown = "Some text\n\n![alt text](http://example.com/image.png)\n\nMore text"
    result = AppleNotesExporter::MarkdownConverter.remove_images(markdown)

    assert_equal "Some text\n\nMore text", result
  end

  def test_remove_images_strips_multiple_images
    markdown = "![img1](url1)\n\nText\n\n![img2](url2)"
    result = AppleNotesExporter::MarkdownConverter.remove_images(markdown)

    assert_equal 'Text', result
  end

  def test_remove_images_handles_empty_alt_text
    markdown = 'Before ![](http://example.com/image.png) After'
    result = AppleNotesExporter::MarkdownConverter.remove_images(markdown)

    assert_equal 'Before  After', result
  end

  def test_convert_with_strip_images_removes_images
    html = '<p>Text</p><img src="http://example.com/img.png" alt="test"><p>More</p>'
    result = AppleNotesExporter::MarkdownConverter.convert(html, strip_images: true)

    refute_includes result, '![test]'
    assert_includes result, 'Text'
    assert_includes result, 'More'
  end

  def test_convert_without_strip_images_keeps_images
    html = '<p>Text</p><img src="http://example.com/img.png" alt="test"><p>More</p>'
    result = AppleNotesExporter::MarkdownConverter.convert(html, strip_images: false)

    assert_includes result, 'Text'
    assert_includes result, 'More'
  end
end
