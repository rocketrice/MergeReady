require "test_helper"

class RecommendationsControllerTest < ActionDispatch::IntegrationTest
  def fake_presenter(id)
    issue = {
      id: id,
      title: "Title #{id}",
      body: "body",
      url: "https://github.com/example/repo/issues/#{id}",
      repo_full_name: "example/repo",
      score: 80,
      score_breakdown: {},
      repo: { stars: 100, language: "Ruby", description: "desc" }
    }
    RecommendationPresenter.new(issue, repo_summary: "S", issue_plain_english: "P", starter_hints: [])
  end

  test "GET / renders the form" do
    get root_path
    assert_response :success
    assert_select "form[action=?]", recommendations_path
  end

  test "POST /recommendations with valid params renders cards and logs a query" do
    Recommendations::Build.stubs(:call).returns([ fake_presenter(1), fake_presenter(2) ])

    assert_difference -> { Query.count }, 1 do
      post recommendations_path, params: {
        language: "ruby",
        experience: "beginner",
        time_commitment: "short"
      }
    end

    assert_response :success
    assert_select "article", minimum: 2
    query = Query.last
    assert_equal "ruby", query.language
    assert_equal 2, query.result_count
    assert_equal 2, query.result_issue_urls.size
  end

  test "POST /recommendations with invalid params re-renders form with error" do
    post recommendations_path, params: { language: "", experience: "", time_commitment: "" }
    assert_response :unprocessable_content
    assert_match(/Please choose a language/, response.body)
  end

  test "POST /recommendations renders rate-limit message on Octokit::TooManyRequests" do
    Recommendations::Build.stubs(:call).raises(Octokit::TooManyRequests.new)

    post recommendations_path, params: {
      language: "ruby",
      experience: "beginner",
      time_commitment: "short"
    }

    assert_response :service_unavailable
    assert_match(/rate limit/i, response.body)
  end
end
