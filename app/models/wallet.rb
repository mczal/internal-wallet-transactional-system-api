class Wallet < ApplicationRecord
  belongs_to :owner, polymorphic: true

  has_many :outgoing_transactions, class_name: "Transaction", foreign_key: :source_wallet_id,
    inverse_of: :source_wallet, dependent: :restrict_with_exception
  has_many :incoming_transactions, class_name: "Transaction", foreign_key: :target_wallet_id,
    inverse_of: :target_wallet, dependent: :restrict_with_exception
end
