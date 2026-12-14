require "rails_helper"

RSpec.describe EtoroStocksService, type: :service do
  let(:user) { create(:user) }
  let(:base) { "https://public-api.etoro.com/api/v1" }
  let(:service) { EtoroStocksService.new(user) }
  let(:positions) do
    [
      { "instrumentID" => 1, "initialAmountInDollars" => 10.0, "units" => 2.0 },
      { "instrumentID" => 2, "initialAmountInDollars" => 30.0, "units" => 3.0 }
    ]
  end
  let(:instruments) do
    [
      { "instrumentID" => 1, "instrumentDisplayName" => "Apple", "images" => [ { "uri" => "https://example.com/1.png" } ] },
      { "instrumentID" => 2, "instrumentDisplayName" => "Tesla", "images" => [] }
    ]
  end
  let(:rates) { [ { "instrumentID" => 1, "bid" => 7.0 }, { "instrumentID" => 2, "bid" => 9.0 } ] }

  def json(body)
    { status: 200, body: body.to_json, headers: { "Content-Type" => "application/json" } }
  end

  before do
    create(:api_credential, :etoro, user: user)
    stub_request(:get, "#{base}/trading/info/portfolio").to_return(json("clientPortfolio" => { "positions" => positions }))
    stub_request(:get, "#{base}/market-data/instruments").to_return(json("instrumentDisplayDatas" => instruments))
    stub_request(:get, "#{base}/market-data/instruments/rates").with(query: { instrumentIds: "1,2" }).to_return(json("rates" => rates))
  end

  it "creates a snapshot with its stocks" do
    service.call

    snapshot = user.stock_snapshots.last
    expect(snapshot.total_value).to eq(41.0)
    expect(snapshot.stocks.pluck(:name, :price, :invested_amount)).to contain_exactly([ "Apple", 14.0, 10.0 ], [ "Tesla", 27.0, 30.0 ])
  end

  context "when one stock has no rate" do
    let(:rates) { [ { "instrumentID" => 1, "bid" => 7.0 } ] }

    it "skips it and saves the rest" do
      service.call
      expect(user.stock_snapshots.last.stocks.pluck(:name)).to eq([ "Apple" ])
    end
  end

  context "when the user has no positions" do
    let(:positions) { [] }

    it "does nothing" do
      expect { service.call }.not_to change(StockSnapshot, :count)
    end
  end

  it "does not leave an empty snapshot when saving stocks fails" do
    allow(Stock).to receive(:insert_all!).and_raise(ActiveRecord::StatementInvalid)
    expect { service.call }.to raise_error(ActiveRecord::StatementInvalid)
    expect(StockSnapshot.count).to eq(0)
  end

  it "raises on invalid credentials" do
    stub_request(:get, "#{base}/trading/info/portfolio").to_return(status: 401)
    expect { service.call }.to raise_error("Invalid credentials")
  end

  it "raises Faraday errors on timeout and server error" do
    stub_request(:get, "#{base}/trading/info/portfolio").to_timeout
    expect { service.call }.to raise_error(Faraday::ConnectionFailed)

    stub_request(:get, "#{base}/trading/info/portfolio").to_return(status: 500)
    expect { service.call }.to raise_error(Faraday::ServerError)
  end
end
