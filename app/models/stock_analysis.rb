class StockAnalysis < ApplicationRecord
  SECTIONS = %w[summary risks advice].freeze
  ## Older pending analyses are treated as failed, so the user can try again
  PENDING_LIMIT = 10.minutes

  belongs_to :stock_snapshot

  enum :status, { pending: "pending", completed: "completed", failed: "failed" }

  validate :sections_are_valid

  def in_progress?
    pending? && created_at > PENDING_LIMIT.ago
  end

  private

  def sections_are_valid
    if sections.blank?
      errors.add(:base, "Choose at least one option")
    elsif (sections - SECTIONS).any?
      errors.add(:base, "Unknown option selected")
    end
  end
end
