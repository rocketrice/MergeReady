require "test_helper"

module Ranking
  class ScorerTest < ActiveSupport::TestCase
    def issue(overrides = {})
      {
        id: 1,
        title: "Example",
        body: "x" * 400,
        labels: [ "good first issue" ],
        comments: 1,
        created_at: 2.days.ago,
        updated_at: 1.day.ago,
        repo_full_name: "example/alpha",
        repo: {
          full_name: "example/alpha",
          stars: 1000,
          open_issues_count: 20,
          pushed_at: 1.day.ago,
          language: "Ruby",
          archived: false,
          description: "desc"
        }
      }.deep_merge(overrides)
    end

    test "exact language match awards full language points" do
      b = Scorer.breakdown(issue, language: "ruby", experience: "beginner")
      assert_equal Weights::VALUES[:language], b[:language]
    end

    test "unrelated language scores zero for language factor" do
      b = Scorer.breakdown(issue(repo: { language: "Haskell" }), language: "ruby", experience: "beginner")
      assert_equal 0, b[:language]
    end

    test "related language earns partial points" do
      b = Scorer.breakdown(issue(repo: { language: "JavaScript" }), language: "typescript", experience: "beginner")
      assert b[:language] > 0
      assert b[:language] < Weights::VALUES[:language]
    end

    test "very fresh issue gets full freshness points" do
      b = Scorer.breakdown(issue(created_at: 1.day.ago), language: "ruby", experience: "beginner")
      assert_equal Weights::VALUES[:freshness], b[:freshness]
    end

    test "very old issue gets zero freshness points" do
      b = Scorer.breakdown(issue(created_at: 120.days.ago), language: "ruby", experience: "beginner")
      assert_equal 0, b[:freshness]
    end

    test "recent push gets full activity points" do
      b = Scorer.breakdown(issue(repo: { pushed_at: 2.days.ago }), language: "ruby", experience: "beginner")
      assert_equal Weights::VALUES[:activity], b[:activity]
    end

    test "stale push gets zero activity points" do
      b = Scorer.breakdown(issue(repo: { pushed_at: 120.days.ago }), language: "ruby", experience: "beginner")
      assert_equal 0, b[:activity]
    end

    test "good first issue scores max label points" do
      b = Scorer.breakdown(issue(labels: [ "good first issue" ]), language: "ruby", experience: "beginner")
      assert_equal Weights::VALUES[:label], b[:label]
    end

    test "help wanted scores partial label points" do
      b = Scorer.breakdown(issue(labels: [ "help wanted" ]), language: "ruby", experience: "beginner")
      assert b[:label] < Weights::VALUES[:label]
      assert b[:label] > 0
    end

    test "beginner difficulty rewards medium-length bodies and few comments" do
      b = Scorer.breakdown(issue(body: "x" * 300, comments: 2), language: "ruby", experience: "beginner")
      assert_equal Weights::VALUES[:difficulty], b[:difficulty]
    end

    test "maintainer score rewards low open-issue-to-star ratio" do
      healthy = issue(repo: { stars: 10_000, open_issues_count: 10 })
      b = Scorer.breakdown(healthy, language: "ruby", experience: "beginner")
      assert_equal Weights::VALUES[:maintainer], b[:maintainer]
    end

    test "rank sorts descending by score and returns annotated issues" do
      good = issue(created_at: 1.day.ago)
      bad = issue(created_at: 120.days.ago, repo: { pushed_at: 120.days.ago, language: "Haskell" })
      ranked = Scorer.rank([ bad, good ], language: "ruby", experience: "beginner")
      assert_equal [ good[:id], bad[:id] ], ranked.map { |i| i[:id] }
      assert ranked.first[:score] > ranked.last[:score]
      assert ranked.first[:score_breakdown].is_a?(Hash)
    end

    test "total score is the sum of the breakdown" do
      annotated = Scorer.annotate(issue, language: "ruby", experience: "beginner")
      assert_equal annotated[:score_breakdown].values.sum, annotated[:score]
    end
  end
end
