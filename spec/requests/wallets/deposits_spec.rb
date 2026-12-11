require "swagger_helper"

RSpec.describe "Wallet deposits", type: :request do
  let(:user) { create_user }
  let(:Authorization) { bearer_header_for(user) }
  let(:"Idempotency-Key") { SecureRandom.uuid }

  path "/wallet/deposits" do
    post "Deposit into your wallet" do
      tags "Money"
      description "Records a credit to your wallet. Safe to retry with the same Idempotency-Key."
      consumes "application/json"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: "Idempotency-Key", in: :header, type: :string, required: true,
        description: "Unique per intended operation; a retry with the same key replays the first response"
      parameter name: :body, in: :body, schema: { "$ref" => "#/components/schemas/amount_request" }

      response "201", "deposited" do
        schema "$ref" => "#/components/schemas/transaction"

        let(:body) { { amount: "25.50" } }

        run_test! do
          expect(response.parsed_body).to include("type" => "credit", "amount" => "25.50", "target_wallet_id" => user.wallet.id)
          expect(user.balance).to eq(BigDecimal("25.50"))
        end
      end

      response "400", "missing Idempotency-Key header" do
        schema "$ref" => "#/components/schemas/error"

        let(:"Idempotency-Key") { "" }
        let(:body) { { amount: "25.50" } }

        run_test!
      end

      response "422", "invalid amount" do
        schema "$ref" => "#/components/schemas/validation_errors"

        let(:body) { { amount: 25.5 } }

        run_test! do
          expect(response.parsed_body["errors"]["amount"]).to include("must be a string or an integer, not a float")
        end
      end

      response "401", "missing, invalid or expired token" do
        schema "$ref" => "#/components/schemas/error"

        let(:Authorization) { "Bearer not-a-real-token" }
        let(:body) { { amount: "25.50" } }

        run_test!
      end
    end
  end

  it_behaves_like "an idempotent money endpoint" do
    let(:path) { "/wallet/deposits" }
    let(:valid_params) { { amount: "10.00" } }
    let(:other_params) { { amount: "11.00" } }
    let(:invalid_params) { { amount: "-1" } }
  end
end
