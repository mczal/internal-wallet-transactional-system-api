require "rails_helper"

RSpec.describe Debit, type: :model do
  let(:wallet) { User.create!(name: "Jane", email: "jane@example.com").wallet }
  let(:other_wallet) { Team.create!(name: "Engineering").wallet }

  it "withdraws from a source wallet with no target" do
    Credit.create!(target_wallet: wallet, amount: 10)
    debit = Debit.create!(source_wallet: wallet, amount: 10)

    expect(debit.reload).to have_attributes(type: "Debit", source_wallet: wallet, target_wallet: nil)
  end

  it "rejects withdrawing more than the source wallet holds" do
    Credit.create!(target_wallet: wallet, amount: "9.99")
    debit = Debit.new(source_wallet: wallet, amount: 10)

    expect(debit).not_to be_valid
    expect(debit.errors[:amount]).to include("exceeds the source wallet balance")
  end

  it "requires a source wallet" do
    debit = Debit.new(amount: 10)

    expect(debit).not_to be_valid
    expect(debit.errors[:source_wallet]).to include("can't be blank")
  end

  it "rejects a target wallet" do
    debit = Debit.new(source_wallet: wallet, target_wallet: other_wallet, amount: 10)

    expect(debit).not_to be_valid
    expect(debit.errors[:target_wallet_id]).to include("must be blank")
  end
end
