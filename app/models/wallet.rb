class Wallet < ApplicationRecord
  # Serializes money leaving a wallet, so concurrent withdrawals cannot all
  # pass the funds check against the same balance. Unlike FOR UPDATE,
  # FOR NO KEY UPDATE does not block the KEY SHARE lock that foreign key
  # checks take, so transfers crossing between two wallets cannot deadlock.
  OUTGOING_MONEY_LOCK = "FOR NO KEY UPDATE"

  belongs_to :owner, polymorphic: true

  has_many :outgoing_transactions, class_name: "Transaction", foreign_key: :source_wallet_id,
    inverse_of: :source_wallet, dependent: :restrict_with_exception
  has_many :incoming_transactions, class_name: "Transaction", foreign_key: :target_wallet_id,
    inverse_of: :target_wallet, dependent: :restrict_with_exception

  # Every ledger entry that moved money into or out of this wallet.
  def transactions
    Transaction.where(target_wallet_id: id).or(Transaction.where(source_wallet_id: id))
  end

  # Sums the ledger in one statement, so incoming and outgoing entries are
  # read from the same snapshot even while other transactions commit.
  # A transfer never has the same wallet on both sides, so each entry
  # counts exactly once: positive when incoming, negative when outgoing.
  def balance
    signed_amount = Transaction.sanitize_sql_array(
      [ "CASE WHEN target_wallet_id = ? THEN amount ELSE -amount END", id ]
    )

    transactions.sum(Arel.sql(signed_amount))
  end

  # Incoming money cannot overdraw anything, so deposits take no lock.
  def deposit(amount)
    Credit.create!(target_wallet: self, amount: amount)
  end

  def withdraw(amount)
    with_lock(OUTGOING_MONEY_LOCK) do
      Debit.create!(source_wallet: self, amount: amount)
    end
  end

  def transfer_to(target_wallet, amount)
    with_lock(OUTGOING_MONEY_LOCK) do
      Transfer.create!(source_wallet: self, target_wallet: target_wallet, amount: amount)
    end
  end
end
