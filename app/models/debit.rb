# Money leaving the system: a withdrawal from the source wallet.
class Debit < Transaction
  validates :source_wallet, presence: true
  validates :target_wallet_id, absence: true
end
