require "rails_helper"

RSpec.describe GeminiClient do
  let(:url) { "https://generativelanguage.googleapis.com/v1beta/interactions" }
  let(:schema) { { type: "object", properties: { summary: { type: "string" } }, required: [ "summary" ] } }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with("GEMINI_API_KEY").and_return("test-key")
  end

  def stub_gemini(body, status: 200)
    stub_request(:post, url).to_return(status: status, body: body.to_json, headers: { "Content-Type" => "application/json" })
  end

  def generate
    described_class.new.generate(prompt: "Hello", schema: schema)
  end

  it "sends the prompt and schema and returns the parsed answer" do
    request = stub_gemini({
      status: "completed",
      steps: [ { type: "thought" }, { type: "model_output", content: [ { type: "text", text: '{"summary":"Looks fine"}' } ] } ]
    }).with(
      headers: { "x-goog-api-key" => "test-key" },
      body: hash_including("input" => "Hello", "store" => false)
    )

    expect(generate).to eq("summary" => "Looks fine")
    expect(request).to have_been_requested
  end

  it "raises when the answer is not completed" do
    stub_gemini({ status: "incomplete", steps: [] })
    expect { generate }.to raise_error(GeminiClient::Error, /incomplete/)
  end

  it "raises when there is no answer" do
    stub_gemini({ status: "completed", steps: [ { type: "thought" } ] })
    expect { generate }.to raise_error(GeminiClient::Error, /no answer/)
  end

  it "raises on API errors" do
    stub_gemini({ error: {} }, status: 503)
    expect { generate }.to raise_error(Faraday::ServerError)
  end
end
