require "swagger_helper"

RSpec.describe "Wallets", type: :request do
  let(:user) { create_user }
  let(:Authorization) { bearer_header_for(user) }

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
