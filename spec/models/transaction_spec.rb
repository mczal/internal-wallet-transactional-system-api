require "rails_helper"

RSpec.describe Transaction, type: :model do
  let(:wallet) { create_user.wallet }

  def credit(amount)
    Credit.new(target_wallet: wallet, amount: amount)
  end

  it "cannot be stored without an STI type" do
    transaction = Transaction.new(target_wallet: wallet, amount: 10)

    expect(transaction).not_to be_valid
    expect(transaction.errors[:type]).to include("can't be blank")
  end

  describe "amount" do
    it "accepts a positive amount with up to 2 decimal places" do
      expect(credit("10.25")).to be_valid
    end

    it "rejects zero and negative amounts" do
      expect(credit(0)).not_to be_valid
      expect(credit("-5")).not_to be_valid
    end

    it "rejects a missing or non-numeric amount" do
      expect(credit(nil)).not_to be_valid
      expect(credit("ten")).not_to be_valid
    end

    it "rejects more than 2 decimal places instead of rounding them" do
      transaction = credit("10.005")

      expect(transaction).not_to be_valid
      expect(transaction.errors[:amount]).to include("must have at most 2 decimal places")
    end

    it "rejects any float, even one that looks exact" do
      [ 10.5, 0.1 + 0.2, 12_345_678_901_234_567.89 ].each do |float|
        transaction = credit(float)

        expect(transaction).not_to be_valid
        expect(transaction.errors[:amount]).to include("must be a string or an integer, not a float")
      end
    end

    it "accepts integers and BigDecimals" do
      expect(credit(10)).to be_valid
      expect(credit(BigDecimal("10.5"))).to be_valid
    end
  end

  describe "immutability" do
    let!(:transaction) { credit("10.00").tap(&:save!) }

    it "cannot be updated once saved" do
      expect { transaction.update!(amount: 20) }.to raise_error(ActiveRecord::ReadOnlyRecord)
      expect(transaction.reload.amount).to eq(10)
    end

    it "cannot be destroyed once saved" do
      expect { transaction.destroy }.to raise_error(ActiveRecord::ReadOnlyRecord)
      expect(Transaction.exists?(transaction.id)).to be(true)
    end
  end

  describe "database constraints" do
    it "rejects a non-positive amount even when validations are skipped" do
      expect { credit("-1").save!(validate: false) }
        .to raise_error(ActiveRecord::StatementInvalid, /transactions_amount_positive/)
    end

    it "rejects wallets that do not match the type even when validations are skipped" do
      debit_into_wallet = Debit.new(target_wallet: wallet, amount: 10)

      expect { debit_into_wallet.save!(validate: false) }
        .to raise_error(ActiveRecord::StatementInvalid, /transactions_wallets_match_type/)
    end
  end
end
