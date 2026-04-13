require "openai"

module Ai
  module Client
    MODEL = "gpt-4o-mini".freeze
    REQUEST_TIMEOUT_SECONDS = 8

    module_function

    def chat(messages:, response_format: { type: "json_object" }, max_tokens: 400)
      openai.chat(
        parameters: {
          model: MODEL,
          messages: messages,
          response_format: response_format,
          max_tokens: max_tokens,
          temperature: 0.2
        }
      )
    end

    def openai
      @openai ||= OpenAI::Client.new(
        access_token: token,
        request_timeout: REQUEST_TIMEOUT_SECONDS
      )
    end

    def reset!
      @openai = nil
    end

    def token
      ENV["OPENAI_API_KEY"].presence ||
        Rails.application.credentials.dig(:openai_api_key) ||
        "unconfigured"
    end
  end
end
