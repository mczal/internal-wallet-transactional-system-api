# Loads the library on its own, without Rails, as a gem would be.
require "spec_helper"
require "webmock/rspec"
require_relative "../../../lib/latest_stock_price"

RSpec.describe LatestStockPrice::Client do
  subject(:client) { described_class.new(api_key: "test-key") }

  let(:endpoint) { "https://latest-stock-price.p.rapidapi.com/any" }
  # Shaped like the API's documented quotes; the original listing is gone,
  # so these values are illustrative.
  let(:stocks_json) do
    <<~JSON
      [
        { "symbol": "RELIANCE", "identifier": "RELIANCEEQN", "lastPrice": 2734.15, "lastUpdateTime": "11-Dec-2026 15:30:00",
          "meta": { "companyName": "Reliance Industries Limited", "industry": "Refineries", "isin": "INE002A01018" } },
        { "symbol": "TCS", "identifier": "TCSEQN", "lastPrice": 3901.7, "lastUpdateTime": "11-Dec-2026 15:30:00",
          "meta": { "companyName": "Tata Consultancy Services Limited", "industry": "Computers - Software", "isin": "INE467B01029" } },
        { "symbol": "INFY", "identifier": "INFYEQN", "lastPrice": "-", "lastUpdateTime": "11-Dec-2026 15:30:00",
          "meta": { "companyName": "Infosys Limited", "industry": "Computers - Software", "isin": "INE009A01021" } }
      ]
    JSON
  end

  def stub_quotes(status: 200, body: stocks_json)
    stub_request(:get, endpoint).to_return(status: status, body: body, headers: { "Content-Type" => "application/json" })
  end

  it "requires an API key" do
    expect { described_class.new(api_key: " ") }.to raise_error(ArgumentError, "api_key is required")
  end

  it "authenticates with the RapidAPI headers" do
    stub_quotes

    client.price_all

    expect(WebMock).to have_requested(:get, endpoint)
      .with(headers: { "X-RapidAPI-Key" => "test-key", "X-RapidAPI-Host" => "latest-stock-price.p.rapidapi.com" }).once
  end

  describe "#price_all" do
    it "returns every quote, with prices as exact decimals" do
      stub_quotes

      stocks = client.price_all

      expect(stocks.map { |stock| stock["symbol"] }).to eq(%w[RELIANCE TCS INFY])
      expect(stocks.first["lastPrice"]).to eq(BigDecimal("2734.15")).and be_a(BigDecimal)
    end
  end

  describe "#price" do
    it "finds one symbol, ignoring case and spaces" do
      stub_quotes

      expect(client.price(" reliance ")).to include("symbol" => "RELIANCE", "identifier" => "RELIANCEEQN")
    end

    it "returns nil for a symbol the API does not quote" do
      stub_quotes

      expect(client.price("NOPE")).to be_nil
    end
  end

  describe "#prices" do
    it "returns the known symbols in the API's order, with one request" do
      stub_quotes

      stocks = client.prices(%w[tcs NOPE RELIANCE])

      expect(stocks.map { |stock| stock["symbol"] }).to eq(%w[RELIANCE TCS])
      expect(WebMock).to have_requested(:get, endpoint).once
    end
  end

  describe "failures" do
    it "raises on an error status, such as the listing being gone" do
      # The real response since the API was taken down, seen 2026-12-11.
      stub_quotes(status: 404, body: '{"message":"API doesn\'t exists"}')

      expect { client.price_all }.to raise_error(LatestStockPrice::Error, /responded 404: .*API doesn't exists/)
    end

    it "raises on invalid JSON" do
      stub_quotes(body: "<html>oops</html>")

      expect { client.price_all }.to raise_error(LatestStockPrice::Error, /invalid JSON/)
    end

    it "raises when the body is not a list of stocks" do
      stub_quotes(body: '{"stocks":[]}')

      expect { client.price_all }.to raise_error(LatestStockPrice::Error, /Expected a JSON array of stocks, got Hash/)
    end

    it "raises on a timeout" do
      stub_request(:get, endpoint).to_timeout

      expect { client.price_all }.to raise_error(LatestStockPrice::Error, /Could not reach/)
    end
  end
end
