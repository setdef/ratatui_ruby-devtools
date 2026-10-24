# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require "test_helper"
require "ratatui_ruby/devtools/tasks/bump/repository"
require "ratatui_ruby/devtools/tasks/license/contribution"
require "ratatui_ruby/devtools/tasks/license/copyright"

# REUSE-IgnoreStart
class CopyrightTest < DevtoolsTest
  JANE = Repository::Author.new(name: "Jane Doe", email: "jane@example.com")

  # REUSE notices give a year or a range of years, and a range keeps its
  # start when it renews.
  def test_reads_and_renews_a_year_or_a_range
    {
      "a year" => ["2020", "2020 Jane Doe", "2024 Jane Doe"],
      "a range" => ["2016-2022", "2016-2022 Jane Doe", "2016-2024 Jane Doe"],
      "a range with spaces" => ["2016 - 2022", "2016-2022 Jane Doe", "2016-2024 Jane Doe"],
    }.each do |years, (text, read, renewed)|
      copyright = Copyright.parse(text, "Jane Doe")

      assert_equal read, copyright.to_s, years
      assert_equal renewed, copyright.renewal([Contribution.new(author: JANE, year: 2024)]).value.to_s, years
    end
  end

  def test_leaves_a_range_that_already_reaches_the_latest_year
    copyright = Copyright.parse("2016-2024", "Jane Doe")

    refute copyright.renewal([Contribution.new(author: JANE, year: 2023)]).changed?
  end
end
# REUSE-IgnoreEnd
