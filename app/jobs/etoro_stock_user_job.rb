class EtoroStockUserJob < ApplicationJob
  queue_as :default
  retry_on Faraday::Error, attempts: 5, wait: :polynomially_longer

  def perform(user)
    EtoroStocksService.new(user).call
  end
end
