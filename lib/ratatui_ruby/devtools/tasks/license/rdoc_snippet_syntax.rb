# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require_relative "rdoc_comment"
require_relative "snippet"
require_relative "snippet_opening"
require_relative "wrapped_snippet"

# The SPDX wrapper sits between #-- and #++ so RDoc leaves it out of the
# docs.
class RdocSnippetSyntax # :nodoc:
  LICENSE = "MIT-0"

  def extensions
    %w[rb]
  end

  def tracked_patterns
    ["*.rb"]
  end

  def license
    LICENSE
  end

  # RDoc finds the examples, and the ones no wrapper covers are bare.
  def snippets_in(lines)
    examples = examples(lines)
    wrappers = wrapped_in(lines)
    bare = examples.reject { |example| wrappers.any? { |wrapper| wrapper.covers?(example) } }
    (wrappers.map { |wrapper| as_read(wrapper, examples) } + bare).sort_by(&:first)
  end

  def opening(snippet, copyrights)
    prefix = snippet.prefix
    # REUSE-IgnoreStart
    [
      "#{prefix}#--\n",
      "#{prefix}# #{Snippet::BEGIN_TAG}\n",
      *copyrights.map { |copyright| "#{prefix}# #{Snippet::COPYRIGHT_TAG}: #{copyright}\n" },
      "#{prefix}# SPDX-License-Identifier: #{LICENSE}\n",
      "#{prefix}#++\n",
    ]
    # REUSE-IgnoreEnd
  end

  def closing(snippet)
    prefix = snippet.prefix
    [
      "#{prefix}#--\n",
      "#{prefix}# #{Snippet::END_TAG}\n",
      "#{prefix}#++\n",
    ]
  end

  private def examples(lines)
    RdocComment.all_in(lines).flat_map(&:examples)
  end

  # The wrapper from each SnippetBegin to its SnippetEnd. Its code runs from
  # the #++ to the last line before the SnippetEnd that isn't a blank comment,
  # since RDoc ends an example there.
  private def wrapped_in(lines)
    lines.each_index.filter_map do |index|
      next unless lines[index].match?(/^\s*# #{Regexp.escape(Snippet::BEGIN_TAG)}\s*$/)

      prefix = lines[index][/\A\s*/]
      opened = (index + 1).upto(lines.length - 1).find { |line| lines[line].match?(/^#{Regexp.escape(prefix)}#\+\+\s*$/) }
      ended = opened && (opened + 1).upto(lines.length - 1).find { |line| lines[line].match?(/^\s*# #{Regexp.escape(Snippet::END_TAG)}\s*$/) }
      next unless ended

      code_end = ended - 2
      code_end -= 1 while code_end > opened && lines[code_end].match?(/^\s*#\s*$/)
      next unless code_end > opened

      WrappedSnippet.found(
        snippet: Snippet.around(opened + 1, code_end, prefix:),
        opening: SnippetOpening.in(lines, index - 1, opened),
        closing: (ended - 1)..(ended + 1),
        license: LICENSE
      )
    end
  end

  # The wrapper as RDoc reads it. Wrappers once went around every indented
  # comment, list items' text included, so one that doesn't start at an
  # example wraps prose.
  private def as_read(wrapper, examples)
    if examples.any? { |example| example.first == wrapper.first }
      wrapper
    else
      wrapper.around_prose(examples.select { |example| wrapper.covers?(example) })
    end
  end
end
