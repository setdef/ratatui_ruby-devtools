# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require_relative "blame"
require_relative "copyright"
require_relative "snippet"

# One file's snippets brought up to date: each bare snippet asks to be
# wrapped, each wrapped one to be tidied and reopened, and each wrapper that
# comes off to be removed.
class SnippetRevision # :nodoc:
  def initialize(path:, text:, syntax:, author:)
    @path = path
    @original = text
    @syntax = syntax
    @author = author
    @lines = text.lines
    @snippets = syntax.snippets_in(@lines)
    @notices = []
    @wrapped = 0
    @blame = Blame.new(path:, contents: text)
  end

  # Revises from the last snippet back, so the earlier ones stay on the lines
  # blame found them on.
  def run
    @snippets.reverse_each { |snippet| snippet.revise(self) }
    self
  end

  def text
    @lines.join
  end

  def changed?
    text != @original
  end

  # What the revision did, for whoever ran it.
  def messages
    return [] unless changed?

    summary = if @wrapped.zero?
      "Updated: #{@path}"
    else
      "Updated: #{@path} (#{@wrapped} code block(s))"
    end
    [*@notices.map { |notice| "  #{notice}" }, summary]
  end

  def contributions(snippet)
    @blame.contributions([snippet.blame_range], uncommitted_by: @author)
  end

  def license
    @syntax.license
  end

  def wrap(snippet)
    copyrights = contributions(snippet).map { |contribution| Copyright.of(contribution) }.sort_by(&:holder)
    @lines.insert(snippet.last + 1, *@syntax.closing(snippet))
    @lines.insert(snippet.first, *@syntax.opening(snippet, copyrights))
    @wrapped += 1
  end

  def reopen(snippet, renewal)
    opening = renewal.value
    @lines[opening.span] = @syntax.opening(snippet, opening.copyrights)
    @notices.concat(renewal.notices)
  end

  # A wrapper ends right after its code, so blank lines between them move
  # below it.
  def close(snippet, closing)
    after = snippet.last + 1
    between = @lines[after, closing.first - after]
    @lines[after, closing.last + 1 - after] = @lines[closing] + between
  end

  # REUSE 3.3 wants the snippet tag where older wrappers used the file tag.
  def retag(opening)
    @lines[opening.span] = @lines[opening.span].map { |line| Snippet.tag(line) }
  end

  def remove(span)
    @lines[span] = []
  end
end
