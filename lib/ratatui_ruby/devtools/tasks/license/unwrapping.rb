# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

# A wrapper that comes off, with the snippets it held, which are revised on
# their own.
class Unwrapping < Data.define(:opening, :closing, :contents) # :nodoc:
  def first
    opening.first
  end

  def revise(revision)
    revision.remove(closing)
    contents.reverse_each { |snippet| snippet.revise(revision) }
    revision.remove(opening)
  end
end
