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
    # REUSE-IgnoreStart
    ["<!-- #{Snippet::END_TAG} -->\n"]
    # REUSE-IgnoreEnd
  end

  # The last line of the opening wrapper at +first+. A SnippetBegin comment
  # that closes on its own line is followed by the comment holding the SPDX
  # tags, which goes with it.
  private def opening_end(lines, first)
    start = tags_follow?(lines, first) ? first + 1 : first
    start.upto(lines.length - 1).find { |index| lines[index].include?("-->") } || (lines.length - 1)
  end

  private def tags_follow?(lines, first)
    lines[first].include?("-->") && lines[first + 1]&.include?("<!--")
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

        snippets.concat(wrapped_at(lines, document, index, finish))
        index = finish + 1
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

  # The wrapper from the SnippetBegin at +first+ to the SnippetEnd at
  # +finish+. One that doesn't license its code MIT-0 comes off, so the code
  # it held can be wrapped again.
  private def wrapped_at(lines, document, first, finish)
    opening = SnippetOpening.in(lines, first, opening_end(lines, first))
    wrapped = WrappedSnippet.new(snippet: Snippet.around(opening.last + 1, finish - 1), opening:, closing: finish..finish)
    if !licensed?(lines, first)
      [wrapped.unwrapping(snippets_between(lines, document, opening.last + 1, finish))]
    elsif opening.last < finish - 1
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
  private def licensed?(lines, begin_line)
    tags = lines[(begin_line + 1)..].take_while { |line| !line.include?("-->") }
    # REUSE-IgnoreStart
    tags.any? { |line| line.include?(Snippet::COPYRIGHT_TAG) || line.include?(Snippet::FILE_COPYRIGHT_TAG) } &&
      tags.any? { |line| line.include?(LICENSE) && line.include?("SPDX-License-Identifier") }
    # REUSE-IgnoreEnd
  end
end
