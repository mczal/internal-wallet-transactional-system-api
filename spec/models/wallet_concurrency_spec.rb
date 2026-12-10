require "rails_helper"

# Threads need committed data and their own connections, so this group runs
# outside the per-example transaction and cleans up after itself.
RSpec.describe Wallet, "under concurrent writes", type: :model do
  self.use_transactional_tests = false

  let(:jane) { User.create!(name: "Jane", email: "jane@example.com").wallet }
  let(:john) { User.create!(name: "John", email: "john@example.com").wallet }

  after do
    Transaction.delete_all
    Wallet.delete_all
    User.delete_all
  end

  # Releases all threads at once so their writes overlap, and returns each
  # thread's outcome: :ok, or the class of the error it raised.
  def run_in_parallel(count)
    barrier = Concurrent::CyclicBarrier.new(count)
    threads = Array.new(count) do |index|
      Thread.new do
        barrier.wait
        ActiveRecord::Base.connection_pool.with_connection do
          yield index
          :ok
        rescue StandardError => error
          error.class
        end
      end
    end
    threads.map(&:value)
  end

  it "never overdraws a wallet when withdrawals race" do
    jane.deposit(50)

    outcomes = run_in_parallel(10) { Wallet.find(jane.id).withdraw(10) }

    expect(outcomes.tally).to eq(ok: 5, ActiveRecord::RecordInvalid => 5)
    expect(jane.balance).to eq(0)
  end

  it "does not deadlock when transfers between two wallets cross" do
    jane.deposit(100)
    john.deposit(100)

    outcomes = run_in_parallel(10) do |index|
      source, target = index.even? ? [ jane, john ] : [ john, jane ]
      Wallet.find(source.id).transfer_to(target, 1)
    end

    expect(outcomes).to all(eq(:ok))
    expect([ jane.balance, john.balance ]).to eq([ 100, 100 ])
  end
end
