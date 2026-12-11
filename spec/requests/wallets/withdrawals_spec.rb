require "swagger_helper"

RSpec.describe "Wallet withdrawals", type: :request do
  let(:user) { create_user }
  let(:Authorization) { bearer_header_for(user) }
  let(:"Idempotency-Key") { SecureRandom.uuid }

  before { user.wallet.deposit(100) }

  path "/wallet/withdrawals" do
    post "Withdraw from your wallet" do
      tags "Money"
      description "Records a debit from your wallet if it holds enough. Safe to retry with the same Idempotency-Key."
      consumes "application/json"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: "Idempotency-Key", in: :header, type: :string, required: true,
        description: "Unique per intended operation; a retry with the same key replays the first response"
      parameter name: :body, in: :body, schema: { "$ref" => "#/components/schemas/amount_request" }

      response "201", "withdrawn" do
        schema "$ref" => "#/components/schemas/transaction"

        let(:body) { { amount: "40.00" } }

        run_test! do
          expect(response.parsed_body).to include("type" => "debit", "amount" => "40.00", "source_wallet_id" => user.wallet.id)
          expect(user.balance).to eq(60)
        end
      end

      response "422", "not enough money in the wallet" do
        schema "$ref" => "#/components/schemas/validation_errors"

        let(:body) { { amount: "100.01" } }

        run_test! do
          expect(response.parsed_body["errors"]["amount"]).to include("exceeds the source wallet balance")
          expect(user.balance).to eq(100)
        end
      end

      response "400", "missing Idempotency-Key header" do
        schema "$ref" => "#/components/schemas/error"

        let(:"Idempotency-Key") { "" }
        let(:body) { { amount: "40.00" } }

        run_test!
      end

      response "401", "missing, invalid or expired token" do
        schema "$ref" => "#/components/schemas/error"

        let(:Authorization) { "Bearer not-a-real-token" }
        let(:body) { { amount: "40.00" } }

        run_test!
      end
    end
  end

  it_behaves_like "an idempotent money endpoint" do
    let(:path) { "/wallet/withdrawals" }
    let(:valid_params) { { amount: "10.00" } }
    let(:other_params) { { amount: "11.00" } }
    let(:invalid_params) { { amount: "1000.00" } }
  end
end
