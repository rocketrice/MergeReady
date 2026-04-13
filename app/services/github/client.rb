require "octokit"

module Github
  module Client
    module_function

    def search_issues(query, per_page: 30)
      octokit.search_issues(query, per_page: per_page, sort: "updated", order: "desc")
    end

    def repository(full_name)
      Rails.cache.fetch("github:repo:#{full_name}", expires_in: 1.hour) do
        octokit.repository(full_name)
      end
    end

    def octokit
      @octokit ||= Octokit::Client.new(access_token: token).tap do |c|
        c.auto_paginate = false
      end
    end

    def reset!
      @octokit = nil
    end

    def token
      ENV["GITHUB_TOKEN"].presence ||
        Rails.application.credentials.dig(:github_token) ||
        "unconfigured"
    end
  end
end
