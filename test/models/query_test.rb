require "test_helper"

class QueryTest < ActiveSupport::TestCase
  test "valid with all required fields" do
    query = Query.new(
      language: "ruby",
      experience: "beginner",
      time_commitment: "short",
      result_issue_urls: [ "https://github.com/rails/rails/issues/1" ],
      result_count: 1,
      duration_ms: 1234
    )
    assert query.valid?
  end

  test "requires language, experience, time_commitment" do
    query = Query.new
    refute query.valid?
    assert_includes query.errors[:language], "can't be blank"
    assert_includes query.errors[:experience], "can't be blank"
    assert_includes query.errors[:time_commitment], "can't be blank"
  end

  test "result_issue_urls survives a round trip" do
    urls = %w[
      https://github.com/rails/rails/issues/1
      https://github.com/rails/rails/issues/2
    ]
    query = Query.create!(
      language: "ruby",
      experience: "beginner",
      time_commitment: "short",
      result_issue_urls: urls,
      result_count: urls.size,
      duration_ms: 1
    )
    assert_equal urls, query.reload.result_issue_urls
  end
end
