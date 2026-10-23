# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require_relative "unwrapping"

# A Snippet that already has its wrapper, opened by its SnippetOpening and
# closed on the lines of +closing+.
class WrappedSnippet < Data.define(:snippet, :opening, :closing) # :nodoc:
  def first
    snippet.first
  end

  def covers?(other)
    other.first.between?(snippet.first, snippet.last)
  end

  def blame_range
    snippet.blame_range
  end

  # This wrapper coming off, with the snippets it held.
  def unwrapping(contents)
    Unwrapping.new(opening: opening.span, closing:, contents:)
  end

  def revise(revision)
    revision.close(snippet, closing)
    revision.retag(opening)
    renewal = opening.renewal(revision.contributions(self), revision.license)
    revision.reopen(snippet, renewal) if renewal.changed?
  end
end
