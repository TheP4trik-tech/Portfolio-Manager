class StockAnalysisService
  SCHEMA = {
    type: "object",
    properties: {
      summary: { type: "string" },
      risks: { type: "array", items: { type: "string" } },
      advice: { type: "array", items: { type: "string" } }
    },
    required: [ "summary", "risks", "advice" ]
  }.freeze

  INSTRUCTIONS = {
    "summary" => "summary: 2-3 sentences describing the portfolio.",
    "risks" => "risks: the 3-5 most important risks, one sentence each.",
    "advice" => "advice: 3-5 practical suggestions for improving balance and diversification, one sentence each."
  }.freeze

  def initialize(analysis)
    @analysis = analysis
  end

  def call
    result = GeminiClient.new.generate(prompt: prompt, schema: schema)
    @analysis.update!(result: result.slice(*@analysis.sections), status: :completed)
  end

  ## Asks Gemini only for the sections the user selected
  def schema
    SCHEMA.merge(
      properties: SCHEMA[:properties].slice(*@analysis.sections.map(&:to_sym)),
      required: @analysis.sections
    )
  end

  def prompt
    <<~PROMPT
      Analyze this stock portfolio in plain, simple English.

      Return:
      #{INSTRUCTIONS.values_at(*@analysis.sections).map { |line| "- #{line}" }.join("\n")}

      Use only the data below. You have no current news or prices, so do not claim any,
      and do not say when to buy or sell.
      weight_pct is the share of the portfolio, profit_loss_pct is the gain or loss since buying.

      #{JSON.generate(holdings: holdings)}
    PROMPT
  end

  ## Only names and percentages are sent, never amounts of money.
  ## Stock#price is the value of the whole position, and one stock can have several positions.
  def holdings
    stocks = @analysis.stock_snapshot.stocks.to_a
    total = stocks.sum(&:price)
    raise "No stocks to analyze in snapshot #{@analysis.stock_snapshot_id}" unless total.positive?

    stocks.group_by(&:instrument_id).values.map do |positions|
      value = positions.sum(&:price)
      invested = positions.sum { |position| position.invested_amount.to_d }
      {
        name: positions.first.name,
        weight_pct: percentage(value, total),
        profit_loss_pct: invested.positive? ? percentage(value - invested, invested) : nil
      }
    end.sort_by { |holding| -holding[:weight_pct] }
  end

  private

  def percentage(part, whole)
    (part / whole * 100).round(1).to_f
  end
end
