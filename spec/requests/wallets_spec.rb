require "swagger_helper"

RSpec.describe "Wallets", type: :request do
  let(:user) { create_user }
  let(:Authorization) { bearer_header_for(user) }

  path "/wallets" do
    get "List wallets to transfer to" do
      tags "Wallets"
      description "Every wallet with its owner, 25 per page, oldest first. Balances are not included."
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :page, in: :query, type: :integer, required: false, description: "Page number, from 1"

      response "200", "a page of wallets" do
        schema type: :object,
          properties: {
            wallets: { type: :array, items: { "$ref" => "#/components/schemas/wallet_summary" } },
            pagination: { "$ref" => "#/components/schemas/pagination" }
          },
          required: %w[wallets pagination]

        let!(:team) { Team.create!(name: "Engineering") }
        let!(:stock) { Stock.create!(symbol: "TCS", name: "Tata Consultancy Services") }

        run_test! do
          wallets = response.parsed_body["wallets"]
          expect(wallets.map { |wallet| wallet["owner_name"] }).to contain_exactly("Jane", "Engineering", "Tata Consultancy Services")
          expect(wallets).to all(satisfy { |wallet| !wallet.key?("balance") })
          expect(response.parsed_body["pagination"]).to eq("page" => 1, "per_page" => 25, "next_page" => nil)
        end
      end

      response "400", "page is not a positive integer" do
        schema "$ref" => "#/components/schemas/error"

        let(:page) { 0 }

        run_test!
      end

      response "401", "missing, invalid or expired token" do
        schema "$ref" => "#/components/schemas/error"

        let(:Authorization) { "Bearer not-a-real-token" }

        run_test!
      end
    end
  end

  it "pages through every wallet exactly once" do
    headers = { "Authorization" => bearer_header_for(user) }
    30.times { |index| Team.create!(name: "Team #{index}") }

    get "/wallets", headers: headers
    first_page = response.parsed_body
    get "/wallets", params: { page: 2 }, headers: headers
    second_page = response.parsed_body

    ids = (first_page["wallets"] + second_page["wallets"]).map { |wallet| wallet["id"] }
    expect(first_page["wallets"].size).to eq(25)
    expect(first_page["pagination"]["next_page"]).to eq(2)
    expect(second_page["pagination"]["next_page"]).to be_nil
    expect(ids).to match_array(Wallet.pluck(:id))
  end

  path "/wallet" do
    get "Show your wallet" do
      tags "Wallets"
      description "Your wallet's id and its balance, summed from the ledger."
      produces "application/json"
      security [ bearer: [] ]

      response "200", "your wallet" do
        schema "$ref" => "#/components/schemas/wallet"

        before { user.wallet.deposit("105.15") }

        run_test! do
          expect(response.parsed_body).to eq(
            "id" => user.wallet.id, "owner_type" => "User", "owner_name" => "Jane", "balance" => "105.15"
          )
        end
      end

      response "401", "missing, invalid or expired token" do
        schema "$ref" => "#/components/schemas/error"

        let(:Authorization) { "Bearer not-a-real-token" }

        run_test!
      end
    end
  end
end
