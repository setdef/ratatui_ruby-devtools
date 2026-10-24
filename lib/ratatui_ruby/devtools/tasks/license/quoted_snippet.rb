# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

# Code quoted from elsewhere under its own license, such as MIT, which
# requires keeping its notices as they are, whatever the code looks like.
class QuotedSnippet < Data.define(:snippet, :opening) # :nodoc:
  def first
    snippet.first
  end

  def covers?(other)
    snippet.covers?(other)
  end

  def around_prose(_contents)
    self
  end

  def revise(revision)
    revision.retag(opening)
  end
end
