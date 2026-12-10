require "swagger_helper"

RSpec.describe "Sessions", type: :request do
  path "/session" do
    post "Sign in" do
      tags "Sessions"
      description "Exchanges an email and password for a bearer token valid for 30 days."
      consumes "application/json"
      produces "application/json"
      parameter name: :credentials, in: :body, schema: {
        type: :object,
        properties: {
          email: { type: :string, example: "jane@example.com" },
          password: { type: :string, example: "password" }
        },
        required: %w[email password]
      }

      let!(:user) { create_user }

      response "201", "signed in" do
        schema type: :object, properties: { token: { type: :string } }, required: %w[token]

        let(:credentials) { { email: "JANE@example.com", password: UserHelpers::USER_PASSWORD } }

        run_test! do
          token = response.parsed_body["token"]
          expect(Session.find_by_token(token).user).to eq(user)
        end
      end

      response "401", "wrong email or password" do
        schema "$ref" => "#/components/schemas/error"

        let(:credentials) { { email: "jane@example.com", password: "wrong" } }

        run_test! do
          expect(Session.count).to eq(0)
        end
      end
    end

    delete "Sign out" do
      tags "Sessions"
      description "Revokes the bearer token used for this request."
      produces "application/json"
      security [ bearer: [] ]

      let(:user_session) { create_user.sessions.create! }

      response "204", "signed out" do
        let(:Authorization) { "Bearer #{user_session.token}" }

        run_test! do
          expect(Session.find_by_token(user_session.token)).to be_nil
        end
      end

      response "401", "missing, invalid or expired token" do
        schema "$ref" => "#/components/schemas/error"

        let(:Authorization) { "Bearer not-a-real-token" }

        run_test! do
          expect(response.headers["WWW-Authenticate"]).to eq(%(Bearer realm="Application"))
        end
      end
    end
  end

  it "rejects a sign-in request without credentials" do
    post "/session"

    expect(response).to have_http_status(:unauthorized)
  end

  it "rejects sign-out without a token" do
    delete "/session"

    expect(response).to have_http_status(:unauthorized)
  end
end
