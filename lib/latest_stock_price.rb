require "bigdecimal"
require "json"
require "net/http"
require "openssl"

require_relative "latest_stock_price/version"
require_relative "latest_stock_price/client"

# Client for the Latest Stock Price API on RapidAPI (NSE equities). Written
# as a self-contained gem: it needs only the Ruby standard library.
#
#   client = LatestStockPrice::Client.new(api_key: ENV.fetch("RAPIDAPI_KEY"))
#   client.price("RELIANCE")         # => { "symbol" => "RELIANCE", ... } or nil
#   client.prices(%w[RELIANCE TCS])  # => [{ "symbol" => "RELIANCE", ... }, ...]
#   client.price_all                 # => every stock the API quotes
module LatestStockPrice
  class Error < StandardError; end
end
