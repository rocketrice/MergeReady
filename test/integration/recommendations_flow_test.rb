require "test_helper"

class RecommendationsFlowTest < ActionDispatch::IntegrationTest
  setup do
    Github::Client.reset!
    Ai::Client.reset!
    Rails.cache.clear

    @search_body = file_fixture("github/search_issues_ruby.json").read
    @alpha = file_fixture("github/repository_alpha.json").read
    @beta = file_fixture("github/repository_beta.json").read
    @openai_body = file_fixture("openai/explain_issue.json").read
  end

  def stub_github_happy_path
    stub_request(:get, %r{https://api\.github\.com/search/issues})
      .to_return(status: 200, body: @search_body, headers: { "Content-Type" => "application/json" })
    stub_request(:get, "https://api.github.com/repos/example/alpha")
      .to_return(status: 200, body: @alpha, headers: { "Content-Type" => "application/json" })
    stub_request(:get, "https://api.github.com/repos/example/beta")
      .to_return(status: 200, body: @beta, headers: { "Content-Type" => "application/json" })
  end

  test "happy path: form -> full pipeline -> cards" do
    stub_github_happy_path
    stub_request(:post, "https://api.openai.com/v1/chat/completions")
      .to_return(status: 200, body: @openai_body, headers: { "Content-Type" => "application/json" })

    get root_path
    assert_response :success
    assert_select "form"

    post recommendations_path, params: {
      language: "ruby",
      experience: "beginner",
      time_commitment: "short"
    }

    assert_response :success
    assert_select "article", minimum: 1
    assert_match(/Start on GitHub/, response.body)
    assert_match(/Alpha is a small example library/, response.body)
    assert_equal 1, Query.count
  end

  test "AI failure still renders cards with fallback content" do
    stub_github_happy_path
    stub_request(:post, "https://api.openai.com/v1/chat/completions")
      .to_raise(Net::ReadTimeout)

    post recommendations_path, params: {
      language: "ruby",
      experience: "beginner",
      time_commitment: "short"
    }

    assert_response :success
    assert_select "article", minimum: 1
    assert_match(/A small example library for testing/, response.body)
  end

  test "zero-results state" do
    empty = { "total_count" => 0, "incomplete_results" => false, "items" => [] }.to_json
    stub_request(:get, %r{https://api\.github\.com/search/issues})
      .to_return(status: 200, body: empty, headers: { "Content-Type" => "application/json" })

    post recommendations_path, params: {
      language: "ruby",
      experience: "beginner",
      time_commitment: "short"
    }

    assert_response :success
    assert_match(/No strong matches/, response.body)
  end
end
