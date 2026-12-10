class Wallet < ApplicationRecord
  belongs_to :owner, polymorphic: true

  has_many :outgoing_transactions, class_name: "Transaction", foreign_key: :source_wallet_id,
    inverse_of: :source_wallet, dependent: :restrict_with_exception
  has_many :incoming_transactions, class_name: "Transaction", foreign_key: :target_wallet_id,
    inverse_of: :target_wallet, dependent: :restrict_with_exception

  # Sums the ledger in one statement, so incoming and outgoing entries are
  # read from the same snapshot even while other transactions commit.
  # A transfer never has the same wallet on both sides, so each entry
  # counts exactly once: positive when incoming, negative when outgoing.
  def balance
    signed_amount = Transaction.sanitize_sql_array(
      [ "CASE WHEN target_wallet_id = ? THEN amount ELSE -amount END", id ]
    )

    Transaction.where(target_wallet_id: id).or(Transaction.where(source_wallet_id: id))
      .sum(Arel.sql(signed_amount))
  end
end
