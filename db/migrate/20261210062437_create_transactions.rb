class CreateTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :transactions, id: :uuid do |t|
      t.string :type, null: false
      t.references :source_wallet, type: :uuid, foreign_key: { to_table: :wallets }
      t.references :target_wallet, type: :uuid, foreign_key: { to_table: :wallets }
      t.decimal :amount, precision: 20, scale: 2, null: false

      t.timestamps

      t.check_constraint "amount > 0", name: "transactions_amount_positive"
      # Mirrors the STI subclass validations so no write path can store a
      # record whose wallets do not match its type.
      t.check_constraint <<~SQL.squish, name: "transactions_wallets_match_type"
        (type = 'Credit' AND source_wallet_id IS NULL AND target_wallet_id IS NOT NULL)
        OR (type = 'Debit' AND source_wallet_id IS NOT NULL AND target_wallet_id IS NULL)
        OR (type = 'Transfer' AND source_wallet_id IS NOT NULL AND target_wallet_id IS NOT NULL
          AND source_wallet_id <> target_wallet_id)
      SQL
    end
  end
end
