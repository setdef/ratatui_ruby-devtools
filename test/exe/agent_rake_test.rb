# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require "test_helper"

class AgentRakeTest < DevtoolsTest
  AGENT_RAKE = File.expand_path("../../exe/agent_rake", __dir__)

  # A gem runs agent_rake from the installed devtools, so the log belongs
  # in the gem that ran it, not in devtools.
  def test_the_log_lands_in_the_project_that_runs_it
    Dir.mktmpdir do |project|
      File.write(File.join(project, "Rakefile"), %(task(:default) { puts "rake ran here" }\n))

      output, status = Open3.capture2e(RbConfig.ruby, AGENT_RAKE, chdir: project)

      assert status.success?, output
      assert_equal "PASS\n", output
      assert_includes File.read(File.join(project, "tmp", "agent_rake.log")), "rake ran here"
    end
  end
end
