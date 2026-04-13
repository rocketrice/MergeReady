require "test_helper"

module Ranking
  class WeightsTest < ActiveSupport::TestCase
    test "weights sum to 100" do
      assert_equal 100, Ranking::Weights::TOTAL,
        "Weights must sum to 100 to keep scores in the 0..100 range"
    end

    test "every documented factor has a weight" do
      expected = %i[language freshness activity label difficulty maintainer]
      assert_equal expected.sort, Ranking::Weights::VALUES.keys.sort
    end
  end
end
