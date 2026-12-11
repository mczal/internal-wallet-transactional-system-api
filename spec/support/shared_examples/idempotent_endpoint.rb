# Usage: it_behaves_like "an idempotent money endpoint" do
#          let(:path) { "/wallet/deposits" }
#          let(:valid_params) { { amount: "10.00" } }
#          let(:other_params) { { amount: "11.00" } }
#          let(:invalid_params) { { amount: "-1" } }
#        end
# Expects `user`, whose wallet the endpoint moves money for.
RSpec.shared_examples "an idempotent money endpoint" do
  let(:auth_headers) { { "Authorization" => bearer_header_for(user) } }

  def send_request(params, key)
    headers = auth_headers.merge("Content-Type" => "application/json")
    headers["Idempotency-Key"] = key if key
    post path, params: params.to_json, headers: headers
  end

  it "requires an Idempotency-Key header" do
    expect { send_request(valid_params, nil) }.not_to change(Transaction, :count)
    expect(response).to have_http_status(:bad_request)
  end

  it "replays the original response for a retry with the same key" do
    send_request(valid_params, "retry-key")
    original = response.parsed_body

    expect { send_request(valid_params, "retry-key") }.not_to change(Transaction, :count)
    expect(response).to have_http_status(:created)
    expect(response.headers["Idempotent-Replayed"]).to eq("true")
    expect(response.parsed_body).to eq(original)
  end

  it "refuses a key reused for a different request" do
    send_request(valid_params, "reused-key")

    expect { send_request(other_params, "reused-key") }.not_to change(Transaction, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "does not use up the key when the request fails" do
    send_request(invalid_params, "failed-key")
    expect(response).to have_http_status(:unprocessable_content)

    expect { send_request(valid_params, "failed-key") }.to change(Transaction, :count).by(1)
    expect(response).to have_http_status(:created)
  end

  it "keeps keys separate per user" do
    send_request(valid_params, "shared-key")
    other_user = create_user(name: "John")
    other_user.wallet.deposit(100)
    auth_headers["Authorization"] = bearer_header_for(other_user)

    expect { send_request(valid_params, "shared-key") }.to change(Transaction, :count).by(1)
  end
end
