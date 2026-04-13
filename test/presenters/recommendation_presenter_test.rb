require "test_helper"

class RecommendationPresenterTest < ActiveSupport::TestCase
  def base_issue
    {
      id: 1,
      title: "Fix typo",
      body: "There is a typo",
      url: "https://github.com/example/alpha/issues/1",
      repo_full_name: "example/alpha",
      score: 80,
      score_breakdown: { language: 25, freshness: 20, activity: 20, label: 15, difficulty: 0, maintainer: 0 },
      repo: { stars: 1000, language: "Ruby", description: "An example lib" }
    }
  end

  def ai_payload
    {
      repo_summary: "Alpha is a demo library.",
      issue_plain_english: "Fix a typo on line 12.",
      starter_hints: [ "Open README.md", "Search for the misspelled word" ]
    }
  end

  test "uses AI fields when present" do
    p = RecommendationPresenter.new(base_issue, ai_payload)
    assert_equal "Alpha is a demo library.", p.repo_summary
    assert_equal "Fix a typo on line 12.", p.issue_plain_english
    assert_equal 2, p.starter_hints.size
  end

  test "falls back to repo description and issue body when AI is missing" do
    p = RecommendationPresenter.new(base_issue, {})
    assert_equal "An example lib", p.repo_summary
    assert_equal "There is a typo", p.issue_plain_english
    assert_empty p.starter_hints
  end

  test "difficulty and likelihood badges follow score bands" do
    easy = RecommendationPresenter.new(base_issue.merge(score: 90), {})
    assert_equal "Easy", easy.difficulty_badge
    assert_equal "High", easy.likelihood_badge

    medium = RecommendationPresenter.new(base_issue.merge(score: 60), {})
    assert_equal "Medium", medium.difficulty_badge
    assert_equal "Medium", medium.likelihood_badge

    hard = RecommendationPresenter.new(base_issue.merge(score: 20), {})
    assert_equal "Hard", hard.difficulty_badge
    assert_equal "Low", hard.likelihood_badge
  end

  test "repo_url is derived from the full name" do
    p = RecommendationPresenter.new(base_issue, ai_payload)
    assert_equal "https://github.com/example/alpha", p.repo_url
  end
end
