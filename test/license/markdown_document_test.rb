# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require "test_helper"
require "ratatui_ruby/devtools/tasks/license/markdown_document"

class MarkdownDocumentTest < DevtoolsTest
  DOCUMENT = MarkdownDocument.new(lines: [
    "<!-- one line -->\n",
    "<!--\n",
    "inside\n",
    "-->\n",
    "Prose that names a tag.\n",
    "More prose.\n",
    "<!-- later -->\n",
  ])

  # A line outside every comment is its own span, so a wrapper tag that sits
  # in prose never takes the prose after it along.
  def test_finds_the_comment_a_line_sits_in
    {
      "a one-line comment" => [0, 0..0],
      "the line a comment opens on" => [1, 1..3],
      "a line inside a comment" => [2, 1..3],
      "the line a comment closes on" => [3, 1..3],
      "prose after a closed comment" => [4, 4..4],
      "prose before an unrelated comment" => [5, 5..5],
    }.each do |where, (index, span)|
      assert_equal span, DOCUMENT.comment_around(index).span, where
    end
    assert_equal 0..0, MarkdownDocument.new(lines: ["Prose.\n", "<!-- later -->\n"]).comment_around(0).span
  end
end
