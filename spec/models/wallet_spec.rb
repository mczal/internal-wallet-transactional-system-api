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

  describe "#balance" do
    let(:wallet) { user.wallet }
    let(:team_wallet) { Team.create!(name: "Engineering").wallet }

    it "is zero for a wallet with no transactions" do
      expect(wallet.balance).to eq(0)
    end

    it "adds credits and incoming transfers, and subtracts debits and outgoing transfers" do
      Credit.create!(target_wallet: team_wallet, amount: 30)
      Credit.create!(target_wallet: wallet, amount: "100.50")
      Debit.create!(source_wallet: wallet, amount: "20.25")
      Transfer.create!(source_wallet: team_wallet, target_wallet: wallet, amount: 30)
      Transfer.create!(source_wallet: wallet, target_wallet: team_wallet, amount: "5.10")

      expect(wallet.balance).to eq(BigDecimal("105.15"))
    end

    it "only counts transactions involving the wallet" do
      Credit.create!(target_wallet: team_wallet, amount: 70)

      expect(wallet.balance).to eq(0)
      expect(team_wallet.balance).to eq(70)
    end

    it "is available on the owner" do
      Credit.create!(target_wallet: wallet, amount: 12)

      expect(user.balance).to eq(12)
    end
  end

  describe "moving money" do
    let(:wallet) { user.wallet }
    let(:team_wallet) { Team.create!(name: "Engineering").wallet }

    describe "#deposit" do
      it "records a credit and raises the balance" do
        credit = wallet.deposit("25.50")

        expect(credit).to be_a(Credit).and be_persisted
        expect(wallet.balance).to eq(BigDecimal("25.50"))
      end

      it "rejects an invalid amount" do
        expect { wallet.deposit("-1") }.to raise_error(ActiveRecord::RecordInvalid)
        expect(wallet.balance).to eq(0)
      end
    end

    describe "#withdraw" do
      before { wallet.deposit(30) }

      it "records a debit and lowers the balance" do
        debit = wallet.withdraw(30)

        expect(debit).to be_a(Debit).and be_persisted
        expect(wallet.balance).to eq(0)
      end

      it "refuses to overdraw the wallet" do
        expect { wallet.withdraw("30.01") }
          .to raise_error(ActiveRecord::RecordInvalid, /exceeds the source wallet balance/)
        expect(wallet.balance).to eq(30)
      end
    end

    describe "#transfer_to" do
      before { wallet.deposit(30) }

      it "records a transfer and moves the amount between wallets" do
        transfer = wallet.transfer_to(team_wallet, 12)

        expect(transfer).to be_a(Transfer).and be_persisted
        expect([ wallet.balance, team_wallet.balance ]).to eq([ 18, 12 ])
      end

      it "refuses to overdraw the source wallet" do
        expect { wallet.transfer_to(team_wallet, 31) }
          .to raise_error(ActiveRecord::RecordInvalid, /exceeds the source wallet balance/)
        expect([ wallet.balance, team_wallet.balance ]).to eq([ 30, 0 ])
      end
    end
  end

  it "cannot be destroyed once it has transactions" do
    Credit.create!(target_wallet: user.wallet, amount: 10)

    expect { user.wallet.destroy }.to raise_error(ActiveRecord::DeleteRestrictionError)
  end
end
