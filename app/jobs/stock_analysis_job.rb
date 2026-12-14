class StockAnalysisJob < ApplicationJob
  queue_as :default

  ## Handlers are checked from the bottom up, so this one only gets errors that are not retried below
  discard_on(StandardError) { |job, error| job.mark_as_failed(error) }

  ## Gemini is often overloaded for a short time (503)
  retry_on Faraday::ServerError, Faraday::ConnectionFailed, Faraday::TooManyRequestsError,
           attempts: 4, wait: :polynomially_longer do |job, error|
    job.mark_as_failed(error)
  end

  def perform(analysis)
    StockAnalysisService.new(analysis).call
  end

  def mark_as_failed(error)
    analysis = arguments.first
    Rails.logger.error "Stock analysis #{analysis&.id} failed: #{error.class}: #{error.message}"
    analysis&.failed!
  end
end
