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

  def snippets_in(lines)
    snippets_between(lines, MarkdownDocument.new(lines), 0, lines.length)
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

  # The snippets from +start+ up to +stop+. A wrapper with no end leaves the
  # rest of the document alone.
  private def snippets_between(lines, document, start, stop)
    snippets = []
    index = start
    while index < stop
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

  # The wrapper opening at +first+ and closing on the lines of +closing+.
  # One that doesn't license its code MIT-0 comes off, so the code it held
  # can be wrapped again.
  private def wrapped_at(lines, document, first, closing)
    opening = SnippetOpening.in(lines, first, opening_end(document, first))
    wrapped = WrappedSnippet.new(snippet: Snippet.around(opening.last + 1, closing.first - 1), opening:, closing:)
    if !licensed?(lines[opening.span])
      [wrapped.unwrapping(snippets_between(lines, document, opening.last + 1, closing.first))]
    elsif opening.last < closing.first - 1
      [wrapped]
    else
      []
    end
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

  # A wrapper that already credits someone under MIT-0 stays, whoever it
  # credits.
  private def licensed?(opening_lines)
    # REUSE-IgnoreStart
    opening_lines.any? { |line| line.include?(Snippet::COPYRIGHT_TAG) || line.include?(Snippet::FILE_COPYRIGHT_TAG) } &&
      opening_lines.any? { |line| line.include?(LICENSE) && line.include?("SPDX-License-Identifier") }
    # REUSE-IgnoreEnd
  end
end
