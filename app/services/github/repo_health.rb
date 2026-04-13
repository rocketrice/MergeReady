module Github
  class RepoHealth
    STALE_LABELS = %w[stale wontfix blocked invalid duplicate].freeze

    def self.filter(issues) = new(issues).filter

    def initialize(issues)
      @issues = issues
    end

    def filter
      @issues.filter_map { |issue| annotate(issue) }
    end

    private

    def annotate(issue)
      return nil if stale_labels?(issue[:labels])

      repo = fetch_repo(issue[:repo_full_name])
      return nil if repo.nil?
      return nil if repo[:archived]
      return nil if repo[:pushed_at].nil? || repo[:pushed_at] < 60.days.ago
      return nil if abandonment_signal?(repo)

      issue.merge(repo: repo)
    end

    def fetch_repo(full_name)
      return nil if full_name.blank?
      raw = Client.repository(full_name)
      return nil if raw.nil?

      {
        full_name: value(raw, :full_name).to_s,
        stars: value(raw, :stargazers_count).to_i,
        pushed_at: parse_time(value(raw, :pushed_at)),
        description: value(raw, :description).to_s,
        open_issues_count: value(raw, :open_issues_count).to_i,
        archived: value(raw, :archived) == true,
        language: value(raw, :language).to_s
      }
    rescue Octokit::NotFound
      nil
    end

    def stale_labels?(labels)
      Array(labels).any? { |l| STALE_LABELS.include?(l.to_s.downcase) }
    end

    def abandonment_signal?(repo)
      repo[:open_issues_count] > 500 && repo[:stars] < 30
    end

    def value(obj, key)
      return nil if obj.nil?
      if obj.respond_to?(key)
        obj.public_send(key)
      elsif obj.respond_to?(:[])
        obj[key] || obj[key.to_s]
      end
    end

    def parse_time(value)
      return value if value.is_a?(Time) || value.is_a?(ActiveSupport::TimeWithZone)
      return nil if value.blank?
      Time.iso8601(value.to_s)
    rescue ArgumentError
      nil
    end
  end
end
