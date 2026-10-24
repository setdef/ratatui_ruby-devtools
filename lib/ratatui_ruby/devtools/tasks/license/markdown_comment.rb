# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

# An HTML comment in a Markdown document, from the line it opens on to the
# line it closes on, counting from 0.
class MarkdownComment < Data.define(:first, :last) # :nodoc:
  def one_line?
    first == last
  end
end
