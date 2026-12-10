require "rails_helper"

RSpec.describe Credit, type: :model do
  let(:wallet) { User.create!(name: "Jane", email: "jane@example.com").wallet }
  let(:other_wallet) { Team.create!(name: "Engineering").wallet }

  it "deposits into a target wallet with no source" do
    credit = Credit.create!(target_wallet: wallet, amount: 10)

    expect(credit.reload).to have_attributes(type: "Credit", source_wallet: nil, target_wallet: wallet)
  end

  it "requires a target wallet" do
    credit = Credit.new(amount: 10)

    expect(credit).not_to be_valid
    expect(credit.errors[:target_wallet]).to include("can't be blank")
  end

  it "rejects a source wallet" do
    credit = Credit.new(source_wallet: other_wallet, target_wallet: wallet, amount: 10)

    expect(credit).not_to be_valid
    expect(credit.errors[:source_wallet_id]).to include("must be blank")
  end
end
