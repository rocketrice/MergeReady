require "test_helper"

module Ai
  class IssueExplainerTest < ActiveSupport::TestCase
    setup do
      Ai::Client.reset!
      Rails.cache.clear
      @fixture_body = file_fixture("openai/explain_issue.json").read
    end

    def sample_issue(id: 42)
      {
        id: id,
        title: "Fix typo in README",
        body: "There is a typo on line 12.",
        url: "https://github.com/example/alpha/issues/42",
        repo_full_name: "example/alpha",
        repo: { description: "Alpha test library" }
      }
    end

    test "parses a successful AI response into the expected shape" do
      stub_request(:post, "https://api.openai.com/v1/chat/completions")
        .to_return(status: 200, body: @fixture_body, headers: { "Content-Type" => "application/json" })

      result = Ai::IssueExplainer.call(sample_issue)

      assert_equal "Alpha is a small example library for demos.", result[:repo_summary]
      assert_includes result[:issue_plain_english], "typo on line 12"
      assert_equal 3, result[:starter_hints].size
    end

    test "returns fallback when AI raises" do
      stub_request(:post, "https://api.openai.com/v1/chat/completions")
        .to_raise(Net::ReadTimeout)

      result = Ai::IssueExplainer.call(sample_issue)

      assert_equal "Alpha test library", result[:repo_summary]
      assert_includes result[:issue_plain_english], "typo on line 12"
      assert_empty result[:starter_hints]
    end

    test "returns fallback when AI returns unparseable JSON" do
      bad = {
        "choices" => [ { "message" => { "content" => "not json" } } ]
      }.to_json
      stub_request(:post, "https://api.openai.com/v1/chat/completions")
        .to_return(status: 200, body: bad, headers: { "Content-Type" => "application/json" })

      result = Ai::IssueExplainer.call(sample_issue)

      assert_equal "Alpha test library", result[:repo_summary]
      assert_empty result[:starter_hints]
    end

    test "caches by issue id so repeat calls skip the network" do
      stub = stub_request(:post, "https://api.openai.com/v1/chat/completions")
               .to_return(status: 200, body: @fixture_body, headers: { "Content-Type" => "application/json" })

      Ai::IssueExplainer.call(sample_issue(id: 7))
      Ai::IssueExplainer.call(sample_issue(id: 7))

      assert_requested stub, times: 1
    end
  end
end
