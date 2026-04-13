class RecommendationPresenter
  DIFFICULTY_BANDS = {
    easy: 75..100,
    medium: 50..74,
    hard: 0..49
  }.freeze

  LIKELIHOOD_BANDS = {
    high: 75..100,
    medium: 50..74,
    low: 0..49
  }.freeze

  attr_reader :issue, :ai

  def initialize(issue, ai)
    @issue = issue
    @ai = ai || {}
  end

  def id = @issue[:id]
  def title = @issue[:title]
  def url = @issue[:url]
  def score = @issue[:score].to_i
  def score_breakdown = @issue[:score_breakdown] || {}
  def repo_full_name = @issue[:repo_full_name]
  def repo_stars = @issue.dig(:repo, :stars).to_i
  def repo_language = @issue.dig(:repo, :language).to_s
  def repo_url = "https://github.com/#{repo_full_name}"

  def repo_summary
    @ai[:repo_summary].presence || @issue.dig(:repo, :description).to_s.presence || "No description available."
  end

  def issue_plain_english
    @ai[:issue_plain_english].presence || fallback_body
  end

  def starter_hints
    Array(@ai[:starter_hints]).reject(&:blank?)
  end

  def difficulty_badge
    band(DIFFICULTY_BANDS).to_s.capitalize
  end

  def likelihood_badge
    band(LIKELIHOOD_BANDS).to_s.capitalize
  end

  def difficulty_color
    case difficulty_badge
    when "Easy" then "bg-emerald-100 text-emerald-800"
    when "Medium" then "bg-amber-100 text-amber-800"
    else "bg-rose-100 text-rose-800"
    end
  end

  def likelihood_color
    case likelihood_badge
    when "High" then "bg-emerald-100 text-emerald-800"
    when "Medium" then "bg-amber-100 text-amber-800"
    else "bg-rose-100 text-rose-800"
    end
  end

  private

  def band(bands)
    bands.each { |label, range| return label if range.cover?(score) }
    bands.keys.last
  end

  def fallback_body
    body = @issue[:body].to_s.strip
    return "No description provided." if body.empty?
    body.length > 280 ? "#{body[0, 277]}..." : body
  end
end
