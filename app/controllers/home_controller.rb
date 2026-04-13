class HomeController < ApplicationController
  def index
    @languages = MergeReady::LANGUAGES
  end
end
