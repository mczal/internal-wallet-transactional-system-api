# JSON shapes for wallets and ledger entries. Amounts are always strings
# with exactly two decimals, so no client ever parses money as a float.
module WalletJson
  extend ActiveSupport::Concern

  private

  def wallet_summary_json(wallet)
    { id: wallet.id, owner_type: wallet.owner_type, owner_name: wallet.owner.name }
  end

  def wallet_json(wallet)
    wallet_summary_json(wallet).merge(balance: amount_json(wallet.balance))
  end

  def transaction_json(transaction)
    {
      id: transaction.id,
      type: transaction.type.underscore,
      amount: amount_json(transaction.amount),
      source_wallet_id: transaction.source_wallet_id,
      target_wallet_id: transaction.target_wallet_id,
      created_at: transaction.created_at.iso8601(6)
    }
  end

  def amount_json(amount)
    ActiveSupport::NumberHelper.number_to_rounded(amount, precision: 2)
  end
end
