require "swagger_helper"

RSpec.describe "Wallet transactions", type: :request do
  let(:user) { create_user }
  let(:Authorization) { bearer_header_for(user) }

  path "/wallet/transactions" do
    get "List your transactions" do
      tags "Wallets"
      description "Every credit, debit and transfer touching your wallet, newest first, 25 per page."
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :page, in: :query, type: :integer, required: false, description: "Page number, from 1"

      response "200", "a page of transactions" do
        schema type: :object,
          properties: {
            transactions: { type: :array, items: { "$ref" => "#/components/schemas/transaction" } },
            pagination: { "$ref" => "#/components/schemas/pagination" }
          },
          required: %w[transactions pagination]

        let(:team_wallet) { Team.create!(name: "Engineering").wallet }

        before do
          user.wallet.deposit("50.00")
          user.wallet.transfer_to(team_wallet, "20.50")
          team_wallet.deposit(5)
        end

        run_test! do
          transactions = response.parsed_body["transactions"]
          expect(transactions.map { |transaction| [ transaction["type"], transaction["amount"] ] })
            .to eq([ [ "transfer", "20.50" ], [ "credit", "50.00" ] ])
        end
      end

      response "400", "page is not a positive integer" do
        schema "$ref" => "#/components/schemas/error"

        let(:page) { "abc" }

        run_test!
      end

      response "401", "missing, invalid or expired token" do
        schema "$ref" => "#/components/schemas/error"

        let(:Authorization) { "Bearer not-a-real-token" }

        run_test!
      end
    end
  end

  it "pages through the history newest first" do
    30.times { user.wallet.deposit(1) }

    get "/wallet/transactions", params: { page: 2 }, headers: { "Authorization" => bearer_header_for(user) }

    body = response.parsed_body
    expect(body["transactions"].size).to eq(5)
    expect(body["pagination"]).to eq("page" => 2, "per_page" => 25, "next_page" => nil)
    expect(body["transactions"].last["id"]).to eq(user.wallet.transactions.order(:created_at, :id).first.id)
  end
end
