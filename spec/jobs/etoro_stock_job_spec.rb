require "rails_helper"

RSpec.describe EtoroStockJob, type: :job do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }

  before { create(:api_credential, :etoro, user: user) }

  it "queues one job per eToro user" do
    other_etoro_user = create(:user)
    create(:api_credential, :etoro, user: other_etoro_user)
    trading212_user = create(:user)
    create(:api_credential, user: trading212_user)

    EtoroStockJob.perform_now

    expect(EtoroStockUserJob).to have_been_enqueued.exactly(:twice)
    expect(EtoroStockUserJob).to have_been_enqueued.with(user)
    expect(EtoroStockUserJob).to have_been_enqueued.with(other_etoro_user)
  end

  describe EtoroStockUserJob do
    it "syncs the given user" do
      service = instance_double(EtoroStocksService, call: nil)
      allow(EtoroStocksService).to receive(:new).with(user).and_return(service)

      EtoroStockUserJob.perform_now(user)

      expect(service).to have_received(:call)
    end

    it "retries on API errors" do
      allow_any_instance_of(EtoroStocksService).to receive(:call).and_raise(Faraday::TimeoutError)

      expect { EtoroStockUserJob.perform_now(user) }.to have_enqueued_job(EtoroStockUserJob).with(user)
    end

    it "does not retry on invalid credentials" do
      allow_any_instance_of(EtoroStocksService).to receive(:call).and_raise("Invalid credentials")

      expect { EtoroStockUserJob.perform_now(user) }.to raise_error("Invalid credentials")
      expect(EtoroStockUserJob).not_to have_been_enqueued
    end
  end
end
