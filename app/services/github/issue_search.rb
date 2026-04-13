module Github
  class IssueSearch
    def self.call(**kwargs) = new(**kwargs).call

    def initialize(language:, experience:, time_commitment:)
      @language = language
      @experience = experience
      @time_commitment = time_commitment
    end

    def call
      response = Client.search_issues(query_string, per_page: 30)
      items = response.respond_to?(:items) ? response.items : response[:items]
      Array(items).map { |item| normalize(item) }
    end

    def query_string
      parts = [
        "language:#{@language}",
        "state:open",
        "is:issue",
        "no:assignee",
        "archived:false",
        "stars:>50",
        "created:>#{90.days.ago.strftime('%Y-%m-%d')}",
        label_clause,
        comment_clause
      ].compact
      parts.join(" ")
    end

    private

    def label_clause
      case @experience
      when "beginner"
        '(label:"good first issue" OR label:"help wanted")'
      when "intermediate"
        'label:"help wanted"'
      end
    end

    def comment_clause
      case @time_commitment
      when "short" then "comments:<5"
      when "longer" then "comments:<15"
      end
    end

    def normalize(item)
      {
        id: fetch(item, :id),
        title: fetch(item, :title).to_s,
        body: fetch(item, :body).to_s,
        url: fetch(item, :html_url).to_s,
        labels: Array(fetch(item, :labels)).map { |l| fetch(l, :name).to_s },
        comments: fetch(item, :comments).to_i,
        created_at: parse_time(fetch(item, :created_at)),
        updated_at: parse_time(fetch(item, :updated_at)),
        repo_full_name: extract_repo_full_name(fetch(item, :repository_url).to_s)
      }
    end

    def fetch(obj, key)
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

    def extract_repo_full_name(repository_url)
      repository_url.split("/repos/").last.to_s
    end
  end
end
