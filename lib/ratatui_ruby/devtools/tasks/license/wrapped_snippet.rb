# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require_relative "quoted_snippet"
require_relative "unwrapping"

# A Snippet that already has its wrapper, opened by its SnippetOpening and
# closed on the lines of +closing+.
class WrappedSnippet < Data.define(:snippet, :opening, :closing) # :nodoc:
  # Quoted code keeps its notices; the rest is ours to renew.
  def self.found(snippet:, opening:, closing:, license:)
    if opening.quotes?(license)
      QuotedSnippet.new(snippet:, opening:)
    else
      new(snippet:, opening:, closing:)
    end
  end

  def first
    snippet.first
  end

  def covers?(other)
    snippet.covers?(other)
  end

  def blame_range
    snippet.blame_range
  end

  # One of ours around prose comes off, with the examples it held.
  def around_prose(contents)
    Unwrapping.new(opening: opening.span, closing:, contents:)
  end

  def revise(revision)
    revision.close(snippet, closing)
    revision.retag(opening)
    renewal = opening.renewal(revision.contributions(self), revision.license)
    revision.reopen(snippet, renewal) if renewal.changed?
  end
end
