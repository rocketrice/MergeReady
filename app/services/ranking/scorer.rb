module Ranking
  class Scorer
    def self.rank(issues, language:, experience:)
      issues.map { |issue| annotate(issue, language: language, experience: experience) }
            .sort_by { |issue| -issue[:score] }
    end

    def self.annotate(issue, language:, experience:)
      breakdown = breakdown(issue, language: language, experience: experience)
      issue.merge(score: breakdown.values.sum, score_breakdown: breakdown)
    end

    def self.breakdown(issue, language:, experience:)
      {
        language: language_score(issue, language),
        freshness: freshness_score(issue),
        activity: activity_score(issue),
        label: label_score(issue),
        difficulty: difficulty_score(issue, experience),
        maintainer: maintainer_score(issue)
      }
    end

    def self.language_score(issue, language)
      repo_language = issue.dig(:repo, :language).to_s.downcase
      target = language.to_s.downcase
      max = Weights::VALUES[:language]

      return max if repo_language == target
      return (max * 0.6).to_i if Weights::RELATED_LANGUAGES[target]&.include?(repo_language)
      0
    end

    def self.freshness_score(issue)
      created = issue[:created_at]
      return 0 if created.nil?

      days = ((Time.current - created) / 1.day).to_f
      max = Weights::VALUES[:freshness]
      linear_decay(days, zero_below: 7, zero_above: 90, max: max)
    end

    def self.activity_score(issue)
      pushed = issue.dig(:repo, :pushed_at)
      return 0 if pushed.nil?

      days = ((Time.current - pushed) / 1.day).to_f
      max = Weights::VALUES[:activity]
      linear_decay(days, zero_below: 7, zero_above: 60, max: max)
    end

    def self.label_score(issue)
      labels = Array(issue[:labels]).map { |l| l.to_s.downcase }
      max = Weights::VALUES[:label]
      return max if labels.include?("good first issue")
      return (max * 0.66).round if labels.include?("help wanted")
      (max * 0.33).round
    end

    def self.difficulty_score(issue, experience)
      body_length = issue[:body].to_s.length
      comments = issue[:comments].to_i
      max = Weights::VALUES[:difficulty]

      case experience.to_s
      when "beginner"
        return max if body_length.between?(120, 1200) && comments <= 3
        return (max * 0.5).round if body_length.between?(60, 2000) && comments <= 6
        0
      when "intermediate"
        return max if body_length.between?(200, 4000) && comments <= 8
        return (max * 0.5).round if body_length.between?(80, 6000) && comments <= 12
        0
      else
        (max * 0.5).round
      end
    end

    def self.maintainer_score(issue)
      repo = issue[:repo] || {}
      stars = repo[:stars].to_i
      open_issues = repo[:open_issues_count].to_i
      max = Weights::VALUES[:maintainer]

      return 0 if stars.zero?

      ratio = open_issues.to_f / stars
      return max if ratio < 0.05
      return (max * 0.6).round if ratio < 0.15
      return (max * 0.3).round if ratio < 0.3
      0
    end

    def self.linear_decay(days, zero_below:, zero_above:, max:)
      return max if days <= zero_below
      return 0 if days >= zero_above
      span = zero_above - zero_below
      remaining = zero_above - days
      (max * (remaining / span)).round
    end
  end
end
