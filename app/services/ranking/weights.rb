module Ranking
  module Weights
    VALUES = {
      language: 25,
      freshness: 20,
      activity: 20,
      label: 15,
      difficulty: 10,
      maintainer: 10
    }.freeze

    TOTAL = VALUES.values.sum

    RELATED_LANGUAGES = {
      "javascript" => %w[typescript],
      "typescript" => %w[javascript],
      "c" => %w[cpp],
      "cpp" => %w[c]
    }.freeze
  end
end
