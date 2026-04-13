require "test_helper"

module Recommendations
  class BuildTest < ActiveSupport::TestCase
    setup do
      Github::Client.reset!
      Ai::Client.reset!
      Rails.cache.clear
    end

    def build_issue(id:, score_hint: :good)
      {
        id: id,
        title: "Issue #{id}",
        body: "x" * 300,
        url: "https://github.com/example/repo-#{id}/issues/#{id}",
        labels: [ "good first issue" ],
        comments: 1,
        created_at: (score_hint == :good ? 1.day.ago : 120.days.ago),
        updated_at: 1.day.ago,
        repo_full_name: "example/repo-#{id}"
      }
    end

    test "wires pipeline, returns presenters, sorted, top 5" do
      raw_issues = (1..6).map { |i| build_issue(id: i) }

      Github::IssueSearch.stubs(:call).returns(raw_issues)
      Github::RepoHealth.stubs(:filter).with(raw_issues).returns(
        raw_issues.map do |i|
          i.merge(repo: {
            full_name: i[:repo_full_name],
            stars: 1000,
            open_issues_count: 20,
            pushed_at: 1.day.ago,
            language: "Ruby",
            archived: false,
            description: "desc"
          })
        end
      )
      Ai::IssueExplainer.stubs(:call).returns(
        repo_summary: "summary",
        issue_plain_english: "plain",
        starter_hints: [ "hint" ]
      )

      results = Recommendations::Build.call(
        language: "ruby",
        experience: "beginner",
        time_commitment: "short"
      )

      assert_equal 5, results.size
      assert results.all? { |r| r.is_a?(RecommendationPresenter) }
      scores = results.map(&:score)
      assert_equal scores.sort.reverse, scores
    end

    test "returns empty array when no healthy issues" do
      Github::IssueSearch.stubs(:call).returns([])
      Github::RepoHealth.stubs(:filter).returns([])

      results = Recommendations::Build.call(
        language: "ruby",
        experience: "beginner",
        time_commitment: "short"
      )
      assert_empty results
    end
  end
end
