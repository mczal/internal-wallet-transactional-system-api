# Money entering the system: a deposit into the target wallet.
class Credit < Transaction
  validates :source_wallet_id, absence: true
  validates :target_wallet, presence: true
end
