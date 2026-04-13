require "test_helper"

module Github
  class IssueSearchTest < ActiveSupport::TestCase
    setup do
      Github::Client.reset!
      @fixture = file_fixture("github/search_issues_ruby.json").read
    end

    test "query string includes language, state, labels, and comment cap" do
      search = Github::IssueSearch.new(
        language: "ruby",
        experience: "beginner",
        time_commitment: "short"
      )
      q = search.query_string

      assert_includes q, "language:ruby"
      assert_includes q, "state:open"
      assert_includes q, "is:issue"
      assert_includes q, "no:assignee"
      assert_includes q, "archived:false"
      assert_includes q, "stars:>50"
      assert_includes q, 'label:"good first issue"'
      assert_includes q, "comments:<5"
    end

    test "intermediate experience drops good-first-issue constraint" do
      q = Github::IssueSearch.new(
        language: "python",
        experience: "intermediate",
        time_commitment: "longer"
      ).query_string

      refute_includes q, "good first issue"
      assert_includes q, 'label:"help wanted"'
      assert_includes q, "comments:<15"
    end

    test "call normalizes search response into issue hashes" do
      stub_request(:get, %r{https://api\.github\.com/search/issues})
        .to_return(status: 200, body: @fixture, headers: { "Content-Type" => "application/json" })

      issues = Github::IssueSearch.call(
        language: "ruby",
        experience: "beginner",
        time_commitment: "short"
      )

      assert_equal 2, issues.size

      first = issues.first
      assert_equal 1001, first[:id]
      assert_equal "Fix typo in README", first[:title]
      assert_equal "https://github.com/example/alpha/issues/42", first[:url]
      assert_equal [ "good first issue", "documentation" ], first[:labels]
      assert_equal "example/alpha", first[:repo_full_name]
      assert_equal 1, first[:comments]
      assert_kind_of Time, first[:created_at]
    end
  end
end
