class EtoroStocksService
  def initialize(user)
    @user = user
    @credentials = @user.api_credentials.find_by(provider: "etoro")
  end

  def call
    portfolio_stocks = get_portfolio_stocks
    if portfolio_stocks.empty?
      Rails.logger.info "No eToro positions for user #{@user.id}"
      return
    end

    create_stock_snapshot(get_stock_info(portfolio_stocks))
  end

  def etoro_api_connection
    if  @credentials.api_id.nil? || @credentials.api_key.nil?
      raise "Etoro credentials not provided"
    end
    conn = Faraday.new("https://public-api.etoro.com") do |f|
      f.headers["x-request-id"] = SecureRandom.uuid ## Needed to make Etoro request
      f.headers["x-api-key"] = @credentials.api_id
      f.headers["x-user-key"] = @credentials.api_key
      f.request :url_encoded
      f.response :json
      f.response :raise_error
      f.options.timeout =  10
      f.options.open_timeout = 10 ## 10 sec timeout for connection
      f.request :retry, max: 3, exceptions: [ Faraday::ConnectionFailed, Faraday::TimeoutError ]
      ## retrying on only meaningful errors
    end
  end

  def etoro_get(path, params = {})
    etoro_api_connection.get(path, params)
  rescue Faraday::Error => e
    raise "Invalid credentials" if e.response&.dig(:status) == 401
    raise
  end

  def get_portfolio_stocks
    portfolio = etoro_get("/api/v1/trading/info/portfolio").body["clientPortfolio"]
    raise "No portfolio returned from eToro API" if portfolio.nil?

    Array(portfolio["positions"]).map do |stock|
      {
        instrument_id: stock["instrumentID"],
        invested_amount: stock["initialAmountInDollars"],
        units: stock["units"],
        currency: "USD"
      }
    end
  end

  def get_stock_info(stocks)
    instrument_ids = stocks.map { |stock| stock[:instrument_id] }.uniq
    instruments = etoro_get("/api/v1/market-data/instruments").body["instrumentDisplayDatas"]
    rates = etoro_get("/api/v1/market-data/instruments/rates", { instrumentIds: instrument_ids.join(",") }).body["rates"]
    raise "No rates or instruments returned from eToro API" if rates.blank? || instruments.blank?

    instruments_by_id = instruments.index_by { |instrument| instrument["instrumentID"] }
    rates_by_id = rates.index_by { |rate| rate["instrumentID"] }

    result = stocks.filter_map do |stock|
      instrument = instruments_by_id[stock[:instrument_id]]
      rate = rates_by_id[stock[:instrument_id]]
      if instrument.nil? || rate.nil?
        Rails.logger.warn "Missing eToro data for instrument #{stock[:instrument_id]}, skipping"
        next
      end

      stock.merge(
        price: (stock[:units].to_f * rate["bid"].to_f).round(2),
        name: instrument["instrumentDisplayName"],
        icon_uri: instrument.dig("images", 0, "uri")
      )
    end
    raise "No usable eToro stock data for user #{@user.id}" if result.empty?
    result
  end

  def create_stock_snapshot(stocks)
    StockSnapshot.transaction do
      snapshot = StockSnapshot.create!(
        total_value: stocks.sum { |stock| stock[:price] },
        currency: "USD", user: @user, stock_broker: "etoro"
      )
      Stock.insert_all!(stocks.map { |stock| stock.merge(stock_snapshot_id: snapshot.id) })
    end
  end
end
