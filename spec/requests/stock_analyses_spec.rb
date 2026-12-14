require "rails_helper"

RSpec.describe "Stock analyses", type: :request do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }
  let!(:snapshot) { create(:stock_snapshot, :with_stocks, user: user) }

  before { sign_in user }

  it "starts an analysis with the selected sections" do
    post stock_analyses_path, params: { sections: %w[summary risks] }

    expect(response).to redirect_to(stock_snapshots_path)
    analysis = snapshot.stock_analyses.sole
    expect(analysis.sections).to eq(%w[summary risks])
    expect(StockAnalysisJob).to have_been_enqueued.with(analysis)
  end

  it "shows an error when nothing is selected" do
    post stock_analyses_path

    expect(response).to have_http_status(422)
    expect(response.body).to include("Choose at least one option")
    expect(StockAnalysis.count).to eq(0)
    expect(StockAnalysisJob).not_to have_been_enqueued
  end

  it "does not start a second analysis while one is running" do
    create(:stock_analysis, stock_snapshot: snapshot)

    expect { post stock_analyses_path, params: { sections: %w[summary] } }.not_to change(StockAnalysis, :count)
  end

  it "only uses the signed-in user's stocks" do
    other = create(:stock_snapshot, :with_stocks)

    post stock_analyses_path, params: { sections: %w[summary], stock_snapshot_id: other.id }

    expect(other.stock_analyses).to be_empty
  end

  it "requires login" do
    sign_out user
    post stock_analyses_path, params: { sections: %w[summary] }

    expect(response).to redirect_to(new_user_session_path)
  end

  describe "stocks page" do
    it "shows the form" do
      get stock_snapshots_path
      expect(response.body).to include("AI Analysis", 'value="advice"', "Analyze")
    end

    it "shows a running analysis" do
      create(:stock_analysis, stock_snapshot: snapshot)
      get stock_snapshots_path
      expect(response.body).to include("frame-poll", "Analyzing your portfolio")
    end

    it "shows the result and escapes it" do
      create(:stock_analysis, stock_snapshot: snapshot, status: :completed, sections: %w[summary risks],
                              result: { summary: "<script>bad()</script>", risks: [ "Too much Apple" ] })
      get stock_snapshots_path
      expect(response.body).to include("Too much Apple", "&lt;script&gt;bad()")
      expect(response.body).not_to include("<script>bad()")
    end

    it "shows a failed analysis" do
      create(:stock_analysis, stock_snapshot: snapshot, status: :failed)
      get stock_snapshots_path
      expect(response.body).to include("The last analysis didn")
    end
  end
end
