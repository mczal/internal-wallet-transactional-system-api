require "rails_helper"

RSpec.describe Wallet, type: :model do
  let(:user) { User.create!(name: "Jane", email: "jane@example.com") }

  it "requires an owner" do
    wallet = Wallet.new

    expect(wallet).not_to be_valid
    expect(wallet.errors[:owner]).to include("must exist")
  end

  it "allows only one wallet per owner" do
    expect { Wallet.create!(owner: user) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "cannot be destroyed once it has transactions" do
    Credit.create!(target_wallet: user.wallet, amount: 10)

    expect { user.wallet.destroy }.to raise_error(ActiveRecord::DeleteRestrictionError)
  end
end
