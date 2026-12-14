require "rails_helper"

RSpec.describe StockAnalysisService do
  let(:snapshot) { create(:stock_snapshot, :with_stocks) }
  let(:analysis) { create(:stock_analysis, stock_snapshot: snapshot, sections: %w[summary advice]) }
  let(:service) { described_class.new(analysis) }

  it "merges positions of the same stock and calculates percentages" do
    expect(service.holdings).to eq([
      { name: "Apple", weight_pct: 60.0, profit_loss_pct: 20.0 },
      { name: "Tesla", weight_pct: 40.0, profit_loss_pct: -20.0 }
    ])
  end

  it "asks only for the selected sections" do
    expect(service.schema[:properties].keys).to eq(%i[summary advice])
    expect(service.schema[:required]).to eq(%w[summary advice])
    expect(service.prompt).to include("- summary:", "- advice:")
    expect(service.prompt).not_to include("- risks:")
  end

  it "saves only the selected sections" do
    answer = { "summary" => "Fine", "advice" => [ "Diversify" ], "risks" => [ "Not asked for" ] }
    allow_any_instance_of(GeminiClient).to receive(:generate).and_return(answer)

    service.call

    expect(analysis.reload).to be_completed
    expect(analysis.result).to eq("summary" => "Fine", "advice" => [ "Diversify" ])
  end

  it "raises when the snapshot has no stocks" do
    empty = create(:stock_analysis)
    expect { described_class.new(empty).call }.to raise_error(/No stocks/)
  end
end
