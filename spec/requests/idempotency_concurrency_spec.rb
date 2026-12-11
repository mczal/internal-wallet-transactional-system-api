require "rails_helper"

# Simulates a client whose retries race the original request. Threads need
# committed data and their own connections, so this group runs outside the
# per-example transaction and cleans up after itself.
RSpec.describe "Idempotency under concurrent retries", type: :request do
  self.use_transactional_tests = false

  let(:user) { create_user }
  let!(:authorization) { bearer_header_for(user) }

  after do
    [ IdempotencyKey, Session, Transaction, Wallet, User ].each(&:delete_all)
  end

  # Sends the same request from `count` threads released at the same moment
  # and returns each response as [status, parsed body].
  def post_concurrently(count, path, params)
    barrier = Concurrent::CyclicBarrier.new(count)
    headers = { "Authorization" => authorization, "Idempotency-Key" => "same-key", "Content-Type" => "application/json" }

    threads = Array.new(count) do
      Thread.new do
        client = ActionDispatch::Integration::Session.new(Rails.application)
        barrier.wait
        client.post path, params: params.to_json, headers: headers
        [ client.response.status, client.response.parsed_body ]
      end
    end
    threads.map(&:value)
  end

  it "deposits once when the same request arrives many times at once" do
    responses = post_concurrently(8, "/wallet/deposits", { amount: "10.00" })

    expect(responses.map(&:first)).to all(eq(201))
    expect(responses.map(&:last).uniq.size).to eq(1)
    expect(user.wallet.transactions.count).to eq(1)
    expect(user.balance).to eq(10)
  end

  it "replays the success, not a funds error, when withdrawing the whole balance races" do
    user.wallet.deposit(10)

    responses = post_concurrently(8, "/wallet/withdrawals", { amount: "10.00" })

    expect(responses.map(&:first)).to all(eq(201))
    expect(responses.map(&:last).uniq.size).to eq(1)
    expect(Debit.count).to eq(1)
    expect(user.balance).to eq(0)
  end
end
