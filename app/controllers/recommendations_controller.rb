class RecommendationsController < ApplicationController
  rescue_from Octokit::Error, with: :github_unavailable
  rescue_from Octokit::TooManyRequests, with: :rate_limited

  def create
    unless valid_params?
      @languages = MergeReady::LANGUAGES
      @error = "Please choose a language, experience level, and time commitment."
      return render "home/index", status: :unprocessable_content
    end

    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    @recommendations = Recommendations::Build.call(
      language: params[:language],
      experience: params[:experience],
      time_commitment: params[:time_commitment]
    )
    duration_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0) * 1000).to_i

    Query.create!(
      language: params[:language],
      experience: params[:experience],
      time_commitment: params[:time_commitment],
      result_issue_urls: @recommendations.map(&:url),
      result_count: @recommendations.size,
      duration_ms: duration_ms
    )

    @summary = "Showing #{@recommendations.size} recommendations for " \
               "#{params[:language].capitalize} · #{params[:experience].capitalize} · #{params[:time_commitment].capitalize}"

    render :create
  end

  private

  def valid_params?
    MergeReady::LANGUAGES.include?(params[:language]) &&
      MergeReady::EXPERIENCE_LEVELS.include?(params[:experience]) &&
      MergeReady::TIME_COMMITMENTS.include?(params[:time_commitment])
  end

  def rate_limited
    @languages = MergeReady::LANGUAGES
    @error = "GitHub rate limit reached. Try again in a few minutes."
    render "home/index", status: :service_unavailable
  end

  def github_unavailable
    @languages = MergeReady::LANGUAGES
    @error = "GitHub is temporarily unavailable. Try again shortly."
    render "home/index", status: :bad_gateway
  end
end
