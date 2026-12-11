module LatestStockPrice
  # The API serves every quote from one endpoint, GET /any, which returns a
  # JSON array of stocks. Looking up one symbol or a few is filtering that
  # array, so each call makes exactly one request.
  class Client
    HOST = "latest-stock-price.p.rapidapi.com"
    TIMEOUT_SECONDS = 10
    NETWORK_ERRORS = [ Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError, OpenSSL::SSL::SSLError ].freeze

    def initialize(api_key:)
      raise ArgumentError, "api_key is required" if api_key.to_s.strip.empty?

      @api_key = api_key
    end

    # The quote for one symbol, matched case-insensitively, or nil if the
    # API does not quote it.
    def price(symbol)
      prices([ symbol ]).first
    end

    # Quotes for the symbols the API knows, in the API's order. Unknown
    # symbols are left out.
    def prices(symbols)
      wanted = symbols.map { |symbol| normalize(symbol) }
      price_all.select { |stock| wanted.include?(normalize(stock["symbol"])) }
    end

    def price_all
      stocks = parse(get("/any"))
      raise Error, "Expected a JSON array of stocks, got #{stocks.class}" unless stocks.is_a?(Array)

      stocks
    end

    private

    def get(path)
      request = Net::HTTP::Get.new(path)
      request["X-RapidAPI-Key"] = @api_key
      request["X-RapidAPI-Host"] = HOST

      response = http.request(request)
      raise Error, "Latest Stock Price API responded #{response.code}: #{response.body}" unless response.is_a?(Net::HTTPSuccess)

      response.body
    rescue *NETWORK_ERRORS => error
      raise Error, "Could not reach the Latest Stock Price API: #{error.message}"
    end

    def http
      Net::HTTP.new(HOST, 443).tap do |connection|
        connection.use_ssl = true
        connection.open_timeout = TIMEOUT_SECONDS
        connection.read_timeout = TIMEOUT_SECONDS
      end
    end

    # BigDecimal keeps prices exact; a Float would turn 2734.15 into
    # something slightly different.
    def parse(body)
      JSON.parse(body, decimal_class: BigDecimal)
    rescue JSON::ParserError => error
      raise Error, "Latest Stock Price API returned invalid JSON: #{error.message}"
    end

    def normalize(symbol)
      symbol.to_s.strip.upcase
    end
  end
end
