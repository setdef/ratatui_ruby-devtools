# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require "date"
require_relative "renewal"

# A notice's year is its latest. A range keeps the year it starts from, which
# is +since+.
class Copyright < Data.define(:year, :holder, :since) # :nodoc:
  # Non-capturing, because the syntaxes read the holder from the group after
  # it.
  YEARS = /\d{4}(?:\s*-\s*\d{4})?/

  def initialize(year:, holder:, since: nil)
    super
  end

  def self.parse(years, holder)
    since, year = years.scan(/\d{4}/).map(&:to_i).minmax
    new(year:, holder: holder.strip, since: (since if since < year))
  end

  def self.of(contribution)
    new(year: contribution.year, holder: contribution.author.to_s)
  end

  # For work with no history to credit, such as an empty file.
  def self.yours(author)
    new(year: Date.today.year, holder: author.to_s)
  end

  # A holder matches an author when any word of the holder appears in the
  # author's name and email, so "Jane Doe <...>" matches either name.
  def self.latest_year(contributions, words)
    contributions.select { |contribution| words.any? { |word| contribution.author.to_s.include?(word) } }
      .map(&:year).max
  end

  def held_by?(author)
    [author.name, author.email].any? { |identifier| holder.include?(identifier) }
  end

  # Git can know less than the notice does, as when history was rewritten or
  # the work came from elsewhere.
  def renewal(contributions)
    latest_year = self.class.latest_year(contributions, holder.split)
    return Renewal.unchanged(self) unless latest_year && latest_year > year

    Renewal.new(
      value: with(year: latest_year),
      notices: ["Updated #{holder.split.first}'s copyright year: #{year} -> #{latest_year}"]
    )
  end

  def to_s
    if since
      "#{since}-#{year} #{holder}"
    else
      "#{year} #{holder}"
    end
  end
end
