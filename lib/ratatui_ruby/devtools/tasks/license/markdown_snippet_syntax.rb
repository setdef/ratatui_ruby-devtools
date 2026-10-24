# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require_relative "markdown_document"
require_relative "snippet"
require_relative "snippet_opening"
require_relative "wrapped_snippet"

# Fenced code blocks, and the code synced into a README between SYNC markers,
# which the wrapper goes around so syncing doesn't erase it.
class MarkdownSnippetSyntax # :nodoc:
  LICENSE = "MIT-0"
  SYNC_START = /<!--\s*SYNC:START/
  SYNC_END = /<!--\s*SYNC:END/

  def extensions
    %w[md]
  end

  def tracked_patterns
    ["*.md"]
  end

  def license
    LICENSE
  end

  # A wrapper with no end leaves the rest of the document alone.
  def snippets_in(lines)
    document = MarkdownDocument.new(lines)
    snippets = []
    index = 0
    while index < lines.length
      if lines[index].include?(Snippet::BEGIN_TAG)
        finish = index.upto(lines.length - 1).find { |later| lines[later].include?(Snippet::END_TAG) }
        return snippets unless finish

        closing = document.comment_around(finish).span
        snippets.concat(wrapped_at(lines, document, document.comment_around(index).first, closing))
        index = closing.last + 1
        next
      end

      region = sync_region(lines, document, index) || fence_region(document, index)
      if region
        snippets << region
        index = region.last + 1
      else
        index += 1
      end
    end
    snippets
  end

  def opening(_snippet, copyrights)
    # REUSE-IgnoreStart
    [
      "<!-- #{Snippet::BEGIN_TAG} -->\n",
      "<!--\n",
      *copyrights.map { |copyright| "  #{Snippet::COPYRIGHT_TAG}: #{copyright}\n" },
      "  SPDX-License-Identifier: #{LICENSE}\n",
      "-->\n",
    ]
    # REUSE-IgnoreEnd
  end

  def closing(_snippet)
    ["<!-- #{Snippet::END_TAG} -->\n"]
  end

  # The last line of the opening at +first+: the comment holding its
  # SnippetBegin, then each comment after it holding tags, whether one holds
  # them all or each tag has its own.
  private def opening_end(document, first)
    comment = document.comment_at(first)
    while (tags = document.comment_after(comment))&.tags?
      comment = tags
    end
    comment.last
  end

  # The wrapper opening at +first+ and closing on the lines of +closing+. One
  # around nothing has no code to credit, so it stays as it is.
  private def wrapped_at(lines, document, first, closing)
    opening = SnippetOpening.in(lines, first, opening_end(document, first))
    snippet = Snippet.around(opening.last + 1, closing.first - 1)
    snippet.empty? ? [] : [WrappedSnippet.found(snippet:, opening:, closing:, license: LICENSE)]
  end

  private def sync_region(lines, document, start)
    return unless lines[start].match?(SYNC_START)

    code_start = code_end = finish = nil
    (start + 1).upto(lines.length - 1) do |later|
      if document.fence?(later)
        if code_start
          code_end = later
        else
          code_start = later
        end
      elsif lines[later].match?(SYNC_END)
        finish = later
        break
      end
    end
    Snippet.around(start, finish, code: [code_start, code_end]) if code_start && code_end && finish
  end

  private def fence_region(document, start)
    finish = document.fence_end(start)
    Snippet.around(start, finish) if finish
  end
end
