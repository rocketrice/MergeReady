class Query < ApplicationRecord
  validates :language, :experience, :time_commitment, presence: true
  validates :result_count, :duration_ms,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
