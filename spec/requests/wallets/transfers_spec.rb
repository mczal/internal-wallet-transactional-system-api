require "swagger_helper"

RSpec.describe "Wallet transfers", type: :request do
  let(:user) { create_user }
  let(:team_wallet) { Team.create!(name: "Engineering").wallet }
  let(:Authorization) { bearer_header_for(user) }
  let(:"Idempotency-Key") { SecureRandom.uuid }

  before { user.wallet.deposit(100) }

  path "/wallet/transfers" do
    post "Transfer from your wallet to another wallet" do
      tags "Money"
      description "Moves money from your wallet to any wallet listed by GET /wallets, if yours holds enough. " \
        "Safe to retry with the same Idempotency-Key."
      consumes "application/json"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: "Idempotency-Key", in: :header, type: :string, required: true,
        description: "Unique per intended operation; a retry with the same key replays the first response"
      parameter name: :body, in: :body, schema: {
        type: :object,
        properties: {
          target_wallet_id: { type: :string, format: :uuid },
          amount: { type: :string, example: "10.50", description: "A decimal string, never a JSON number" }
        },
        required: %w[target_wallet_id amount]
      }

      response "201", "transferred" do
        schema "$ref" => "#/components/schemas/transaction"

        let(:body) { { target_wallet_id: team_wallet.id, amount: "30.00" } }

        run_test! do
          expect(response.parsed_body).to include(
            "type" => "transfer", "amount" => "30.00",
            "source_wallet_id" => user.wallet.id, "target_wallet_id" => team_wallet.id
          )
          expect([ user.balance, team_wallet.balance ]).to eq([ 70, 30 ])
        end
      end

      response "422", "not enough money, or a transfer to your own wallet" do
        schema "$ref" => "#/components/schemas/validation_errors"

        let(:body) { { target_wallet_id: user.wallet.id, amount: "10.00" } }

        run_test! do
          expect(response.parsed_body["errors"]["target_wallet"]).to include("must differ from the source wallet")
        end
      end

      response "404", "target wallet does not exist" do
        schema "$ref" => "#/components/schemas/error"

        let(:body) { { target_wallet_id: SecureRandom.uuid, amount: "10.00" } }

        run_test! do
          expect(response.parsed_body).to eq("error" => "Wallet not found")
        end
      end

      response "400", "missing Idempotency-Key header" do
        schema "$ref" => "#/components/schemas/error"

        let(:"Idempotency-Key") { "" }
        let(:body) { { target_wallet_id: team_wallet.id, amount: "30.00" } }

        run_test!
      end

      response "401", "missing, invalid or expired token" do
        schema "$ref" => "#/components/schemas/error"

        let(:Authorization) { "Bearer not-a-real-token" }
        let(:body) { { target_wallet_id: team_wallet.id, amount: "30.00" } }

        run_test!
      end
    end
  end

  it "refuses to overdraw your wallet" do
    post "/wallet/transfers",
      params: { target_wallet_id: team_wallet.id, amount: "100.01" }.to_json,
      headers: { "Authorization" => bearer_header_for(user), "Idempotency-Key" => "k", "Content-Type" => "application/json" }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body["errors"]["amount"]).to include("exceeds the source wallet balance")
    expect([ user.balance, team_wallet.balance ]).to eq([ 100, 0 ])
  end

  it_behaves_like "an idempotent money endpoint" do
    let(:path) { "/wallet/transfers" }
    let(:valid_params) { { target_wallet_id: team_wallet.id, amount: "10.00" } }
    let(:other_params) { { target_wallet_id: team_wallet.id, amount: "11.00" } }
    let(:invalid_params) { { target_wallet_id: team_wallet.id, amount: "1000.00" } }
  end
end
