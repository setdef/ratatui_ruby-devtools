# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require_relative "snippet"

# An HTML comment in a Markdown document, from the line it opens on to the
# line it closes on, counting from 0.
class MarkdownComment < Data.define(:first, :last, :text) # :nodoc:
  def span
    first..last
  end

  def holds_line?(index)
    index.between?(first, last)
  end

  # SPDX tags that go with a wrapper's SnippetBegin, rather than opening or
  # closing a wrapper of their own.
  def tags?
    text.include?("SPDX-") && !text.include?(Snippet::BEGIN_TAG) && !text.include?(Snippet::END_TAG)
  end
end
