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
    MarkdownComment.new(first: index, last: comment_close(index))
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
