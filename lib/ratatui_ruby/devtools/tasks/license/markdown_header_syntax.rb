# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require_relative "blame"
require_relative "copyright"
require_relative "existing_header"
require_relative "markdown_document"
require_relative "missing_header"
require_relative "snippet"
require_relative "spdx_header"

class MarkdownHeaderSyntax # :nodoc:
  LICENSE = "CC-BY-SA-4.0"
  # REUSE-IgnoreStart
  COPYRIGHT = /SPDX-FileCopyrightText:\s*(#{Copyright::YEARS})\s+(.+)$/
  LICENSE_LINE = /SPDX-License-Identifier:\s*(.+)$/
  # REUSE-IgnoreEnd

  def extensions
    %w[md]
  end

  def covers?(path)
    path.end_with?(".md")
  end

  def tracked_patterns
    ["*.md"]
  end

  def license_for(_path)
    LICENSE
  end

  # Code blocks hold examples rather than prose, so only prose lines count
  # toward who wrote the document and when.
  def contributions(path, lines, author)
    Blame.new(path).contributions(prose_ranges(lines), uncommitted_by: author)
  end

  def header_in(lines)
    comment = header_comment(lines)
    return MissingHeader.new unless comment

    body = comment.text.partition("-->").first.lines
    copyrights = body.grep(COPYRIGHT) { Copyright.parse($1, $2) }
    license = body.grep(LICENSE_LINE) { $1.strip }.last

    ExistingHeader.new(header: SpdxHeader.new(copyrights:, license:), end_line: comment.last)
  end

  def added(header, lines)
    "#{block(header)}#{lines.join}"
  end

  def replaced(header, lines, end_line)
    first = header_comment(lines).first
    "#{lines.take(first).join}#{block(header)}#{lines.drop(end_line + 1).join}"
  end

  private def header_comment(lines)
    document = MarkdownDocument.new(lines)
    index = 0
    while index < lines.length
      line = lines[index]
      if line.strip.empty?
        index += 1
        next
      end
      return unless line.match?(/\A {0,3}<!--/)

      comment = document.comment_at(index)
      body, closing, trailing = comment.text.partition("-->")
      return if closing.empty? || !trailing.strip.empty? || body.include?(Snippet::BEGIN_TAG)
      return comment if body.match?(COPYRIGHT) || body.match?(LICENSE_LINE)

      index = comment.last + 1
    end
    nil
  end

  private def block(header)
    "<!--\n#{header.commented(' ')}-->\n"
  end

  # Line ranges counting from 1, between the header and each code block.
  private def prose_ranges(lines)
    start = header_length(lines)
    ranges = []
    code_blocks(lines).each do |first, last|
      ranges << [start + 1, first] if start < first
      start = last + 1
    end
    ranges << [start + 1, lines.length] if start < lines.length
    ranges
  end

  private def header_length(lines)
    closing = header_comment(lines)&.last || comment_end(lines)
    closing ? closing + 1 : 0
  end

  # The index of the line closing a comment that opens the file.
  private def comment_end(lines)
    lines.index { |line| line.include?("-->") } if lines.first&.include?("<!--")
  end

  private def code_blocks(lines)
    document = MarkdownDocument.new(lines)
    blocks = []
    index = 0
    while index < lines.length
      closing = document.fence_end(index)
      if closing
        blocks << [index, closing]
        index = closing
      end
      index += 1
    end
    blocks
  end
end
