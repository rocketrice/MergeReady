require "concurrent"

module Recommendations
  class Build
    TOP_N = 5

    def self.call(**kwargs) = new(**kwargs).call

    def initialize(language:, experience:, time_commitment:)
      @language = language
      @experience = experience
      @time_commitment = time_commitment
    end

    def call
      issues = Github::IssueSearch.call(
        language: @language,
        experience: @experience,
        time_commitment: @time_commitment
      )
      healthy = Github::RepoHealth.filter(issues)
      ranked = Ranking::Scorer.rank(healthy, language: @language, experience: @experience).first(TOP_N)
      return [] if ranked.empty?

      explanations = explain_in_parallel(ranked)
      ranked.zip(explanations).map { |issue, ai| RecommendationPresenter.new(issue, ai) }
    end

    private

    def explain_in_parallel(issues)
      futures = issues.map do |issue|
        Concurrent::Promises.future { Ai::IssueExplainer.call(issue) }
      end
      Concurrent::Promises.zip(*futures).value!
    end
  end
end
