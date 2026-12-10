require "rails_helper"

RSpec.describe Transfer, type: :model do
  let(:wallet) { User.create!(name: "Jane", email: "jane@example.com").wallet }
  let(:other_wallet) { Team.create!(name: "Engineering").wallet }

  it "moves money from a source wallet to a target wallet" do
    Credit.create!(target_wallet: wallet, amount: 10)
    transfer = Transfer.create!(source_wallet: wallet, target_wallet: other_wallet, amount: 10)

    expect(transfer.reload).to have_attributes(type: "Transfer", source_wallet: wallet, target_wallet: other_wallet)
  end

  it "rejects transferring more than the source wallet holds" do
    transfer = Transfer.new(source_wallet: wallet, target_wallet: other_wallet, amount: "0.01")

    expect(transfer).not_to be_valid
    expect(transfer.errors[:amount]).to include("exceeds the source wallet balance")
  end

  it "requires both wallets" do
    transfer = Transfer.new(amount: 10)

    expect(transfer).not_to be_valid
    expect(transfer.errors.attribute_names).to include(:source_wallet, :target_wallet)
  end

  it "rejects a transfer to the same wallet" do
    transfer = Transfer.new(source_wallet: wallet, target_wallet: wallet, amount: 10)

    expect(transfer).not_to be_valid
    expect(transfer.errors[:target_wallet]).to include("must differ from the source wallet")
  end
end
