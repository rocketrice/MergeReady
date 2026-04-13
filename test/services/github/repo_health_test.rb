require "test_helper"

module Github
  class RepoHealthTest < ActiveSupport::TestCase
    setup do
      Github::Client.reset!
      Rails.cache.clear
      @alpha = JSON.parse(file_fixture("github/repository_alpha.json").read)
      @beta = JSON.parse(file_fixture("github/repository_beta.json").read)
      @archived = JSON.parse(file_fixture("github/repository_archived.json").read)
    end

    def build_issue(repo_full_name:, labels: [ "help wanted" ])
      {
        id: 1,
        title: "Example",
        body: "body",
        url: "https://github.com/#{repo_full_name}/issues/1",
        labels: labels,
        comments: 1,
        created_at: 10.days.ago,
        updated_at: 1.day.ago,
        repo_full_name: repo_full_name
      }
    end

    test "keeps healthy repos and annotates with repo data" do
      stub_request(:get, "https://api.github.com/repos/example/alpha")
        .to_return(status: 200, body: @alpha.to_json, headers: { "Content-Type" => "application/json" })

      issues = Github::RepoHealth.filter([ build_issue(repo_full_name: "example/alpha") ])

      assert_equal 1, issues.size
      repo = issues.first[:repo]
      assert_equal "example/alpha", repo[:full_name]
      assert_equal 1200, repo[:stars]
      refute repo[:archived]
    end

    test "drops archived repos" do
      stub_request(:get, "https://api.github.com/repos/example/gamma")
        .to_return(status: 200, body: @archived.to_json, headers: { "Content-Type" => "application/json" })

      issues = Github::RepoHealth.filter([ build_issue(repo_full_name: "example/gamma") ])
      assert_empty issues
    end

    test "drops issues with stale labels" do
      stub_request(:get, %r{https://api\.github\.com/repos/.*})
        .to_return(status: 200, body: @alpha.to_json, headers: { "Content-Type" => "application/json" })

      issues = Github::RepoHealth.filter([
        build_issue(repo_full_name: "example/alpha", labels: [ "stale" ])
      ])
      assert_empty issues
    end

    test "drops repos whose last push is older than 60 days" do
      stale = @beta.merge("pushed_at" => 120.days.ago.iso8601)
      stub_request(:get, "https://api.github.com/repos/example/beta")
        .to_return(status: 200, body: stale.to_json, headers: { "Content-Type" => "application/json" })

      issues = Github::RepoHealth.filter([ build_issue(repo_full_name: "example/beta") ])
      assert_empty issues
    end

    test "drops repos with abandonment signal (many open issues, few stars)" do
      abandoned = @beta.merge("open_issues_count" => 600, "stargazers_count" => 20)
      stub_request(:get, "https://api.github.com/repos/example/beta")
        .to_return(status: 200, body: abandoned.to_json, headers: { "Content-Type" => "application/json" })

      issues = Github::RepoHealth.filter([ build_issue(repo_full_name: "example/beta") ])
      assert_empty issues
    end
  end
end
