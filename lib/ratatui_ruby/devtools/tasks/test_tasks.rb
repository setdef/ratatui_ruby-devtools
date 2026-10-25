# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require "rake/tasklib"
require "minitest/test_task"

# Rust tests run with lint, through cargo:test, so this task runs only the
# Ruby tests, for every gem.
class TestTasks < Rake::TaskLib # :nodoc:
  def initialize
    super
    define
  end

  private def define
    Minitest::TestTask.create(:test) do |t|
      t.test_globs = ["test/**/*_test.rb", "test/**/test_*.rb"]
    end
  end
end
