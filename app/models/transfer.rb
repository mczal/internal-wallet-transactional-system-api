# Money moving from the source wallet to a different target wallet.
class Transfer < Transaction
  validates :source_wallet, :target_wallet, presence: true
  validate :wallets_differ

  private

  def wallets_differ
    return if source_wallet_id.nil? || source_wallet_id != target_wallet_id

    errors.add(:target_wallet, "must differ from the source wallet")
  end
end
