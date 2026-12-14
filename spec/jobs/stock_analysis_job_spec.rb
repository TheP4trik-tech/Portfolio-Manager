require "rails_helper"

RSpec.describe StockAnalysisJob, type: :job do
  include ActiveJob::TestHelper

  let(:analysis) { create(:stock_analysis) }

  def stub_service_error(error)
    allow_any_instance_of(StockAnalysisService).to receive(:call).and_raise(error)
  end

  [ Faraday::ServerError, Faraday::TimeoutError, Faraday::ConnectionFailed, Faraday::TooManyRequestsError ].each do |error|
    it "retries on #{error}" do
      stub_service_error(error.new("busy"))

      expect { described_class.perform_now(analysis) }.to have_enqueued_job(described_class).with(analysis)
      expect(analysis.reload).to be_pending
    end
  end

  it "marks the analysis as failed after the last retry" do
    stub_service_error(Faraday::ServerError.new("busy"))

    perform_enqueued_jobs { described_class.perform_later(analysis) }

    expect(analysis.reload).to be_failed
  end

  it "marks the analysis as failed without retrying on other errors" do
    stub_service_error(GeminiClient::Error.new("bad answer"))

    described_class.perform_now(analysis)

    expect(analysis.reload).to be_failed
    expect(described_class).not_to have_been_enqueued
  end
end
