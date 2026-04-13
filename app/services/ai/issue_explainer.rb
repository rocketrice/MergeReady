module Ai
  class IssueExplainer
    CACHE_TTL = 24.hours

    def self.call(issue) = new(issue).call

    def initialize(issue)
      @issue = issue
    end

    def call
      Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
        fetch_from_ai
      end
    rescue => e
      Rails.logger.warn("[Ai::IssueExplainer] #{e.class}: #{e.message}")
      fallback
    end

    def cache_key
      "ai:issue:#{@issue[:id]}"
    end

    private

    def fetch_from_ai
      response = Client.chat(messages: messages)
      content = extract_content(response)
      raise "empty content" if content.blank?
      parsed = JSON.parse(content)
      {
        repo_summary: parsed["repo_summary"].to_s.presence || fallback_repo_summary,
        issue_plain_english: parsed["issue_plain_english"].to_s.presence || fallback_issue_text,
        starter_hints: Array(parsed["starter_hints"]).map(&:to_s).reject(&:blank?)
      }
    rescue JSON::ParserError => e
      Rails.logger.warn("[Ai::IssueExplainer] JSON parse error: #{e.message}")
      fallback
    end

    def messages
      [
        {
          role: "system",
          content: <<~PROMPT
            You help junior developers approach open source issues. You return a single JSON object with exactly these keys:
            - "repo_summary": one sentence, plain English, what the project does
            - "issue_plain_english": 2-3 sentences explaining what the issue is asking for
            - "starter_hints": an array of 2-3 short strings suggesting where to look in the codebase
            Do not include any text outside the JSON object.
          PROMPT
        },
        {
          role: "user",
          content: <<~USER
            Repository: #{@issue[:repo_full_name]}
            Description: #{@issue.dig(:repo, :description)}
            Issue title: #{@issue[:title]}
            Issue body:
            #{@issue[:body].to_s[0, 2000]}
          USER
        }
      ]
    end

    def extract_content(response)
      return nil if response.nil?
      dig_any(response, "choices", 0, "message", "content") ||
        dig_any(response, :choices, 0, :message, :content)
    end

    def dig_any(obj, *keys)
      keys.reduce(obj) do |acc, key|
        break nil if acc.nil?
        if acc.is_a?(Array)
          acc[key]
        elsif acc.respond_to?(:dig)
          acc[key] || (key.is_a?(Symbol) ? acc[key.to_s] : acc[key.to_sym])
        end
      end
    end

    def fallback
      {
        repo_summary: fallback_repo_summary,
        issue_plain_english: fallback_issue_text,
        starter_hints: []
      }
    end

    def fallback_repo_summary
      @issue.dig(:repo, :description).to_s.presence || "No description available."
    end

    def fallback_issue_text
      body = @issue[:body].to_s.strip
      return "No issue description provided." if body.empty?
      body.length > 280 ? "#{body[0, 277]}..." : body
    end
  end
end
