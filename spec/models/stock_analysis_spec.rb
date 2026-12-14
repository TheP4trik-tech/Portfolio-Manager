require "rails_helper"

RSpec.describe StockAnalysis, type: :model do
  it "needs at least one section" do
    analysis = build(:stock_analysis, sections: [])

    expect(analysis).not_to be_valid
    expect(analysis.errors.full_messages).to eq([ "Choose at least one option" ])
  end

  it "rejects unknown sections" do
    expect(build(:stock_analysis, sections: %w[summary password])).not_to be_valid
  end

  it "stops counting old pending analyses as in progress" do
    expect(create(:stock_analysis)).to be_in_progress
    expect(create(:stock_analysis, created_at: 11.minutes.ago)).not_to be_in_progress
    expect(create(:stock_analysis, status: :completed)).not_to be_in_progress
  end
end
