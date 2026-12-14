class EtoroStockJob < ApplicationJob
  queue_as :default

  def perform
    User.joins(:api_credentials).where(api_credentials: { provider: "etoro" }).distinct.find_each do |user|
      EtoroStockUserJob.perform_later(user)
    end
  end
end
