# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require_relative "markdown_comment"

class MarkdownDocument < Data.define(:lines) # :nodoc:
  FENCE = /^(````*)\w*$/

  def fence?(index)
    lines[index].match?(FENCE)
  end

  def comment_opens?(index)
    lines.fetch(index, "").include?("<!--")
  end

  def comment_at(index)
    last = comment_close(index)
    MarkdownComment.new(first: index, last:, text: lines[index..last].join)
  end

  # The comment that line +index+ sits in, which can open on a line above it.
  # A line in no comment stands alone, so prose after it stays out.
  def comment_around(index)
    first = index.downto(0).find { |earlier| comment_opens?(earlier) }
    comment = first && comment_at(first)
    if comment&.holds_line?(index)
      comment
    else
      MarkdownComment.new(first: index, last: index, text: lines[index])
    end
  end

  # The comment that opens on the line after +comment+ closes, if one does.
  def comment_after(comment)
    comment_at(comment.last + 1) if comment_opens?(comment.last + 1)
  end

  # The line that closes the fence opening at +index+, when one does.
  def fence_end(index)
    marker = lines[index][FENCE, 1]
    return unless marker

    closing = /^#{Regexp.escape(marker)}$/
    (index + 1).upto(lines.length - 1).find { |later| lines[later].match?(closing) }
  end

  # A comment that never closes runs to the end of the document.
  private def comment_close(index)
    index.upto(lines.length - 1).find { |later| lines[later].include?("-->") } || (lines.length - 1)
  end
end
