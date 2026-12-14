FactoryBot.define do
  factory :stock_snapshot do
    user
    total_value { 1000 }
    currency { "USD" }
    stock_broker { "etoro" }

    ## insert_all! like EtoroStocksService, because it skips the Stock validations
    trait :with_stocks do
      after(:create) do |snapshot|
        stock = { currency: "USD", units: 1, icon_uri: nil, stock_snapshot_id: snapshot.id }
        Stock.insert_all!([
          stock.merge(name: "Apple", instrument_id: 1001, price: 500, invested_amount: 400),
          stock.merge(name: "Apple", instrument_id: 1001, price: 100, invested_amount: 100),
          stock.merge(name: "Tesla", instrument_id: 1111, price: 400, invested_amount: 500)
        ])
      end
    end
  end

  factory :stock_analysis do
    stock_snapshot
    sections { StockAnalysis::SECTIONS }
  end
end
