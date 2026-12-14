class GeminiClient
  class Error < StandardError; end

  def generate(prompt:, schema:)
    body = connection.post("/v1beta/interactions", {
      model: "gemini-3.1-flash-lite",
      input: prompt,
      store: false,
      response_format: { type: "text", mime_type: "application/json", schema: schema }
    }).body
    raise Error, "Gemini status: #{body["status"]}" unless body["status"] == "completed"

    output = body["steps"].select { |s| s["type"] == "model_output" }.last
    raise Error, "Gemini returned no answer" if output.nil?
    JSON.parse(output["content"].filter_map { |c| c["text"] }.join)
  end

  private

  def connection
    Faraday.new("https://generativelanguage.googleapis.com") do |f|
      f.headers["x-goog-api-key"] = ENV.fetch("GEMINI_API_KEY")
      f.headers["Api-Revision"] = "2026-05-20"
      f.request :json
      f.response :json
      f.response :raise_error
      f.options.timeout = 60
    end
  end
end
