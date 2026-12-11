class AddCreatedAtIndexToWallets < ActiveRecord::Migration[8.1]
  def change
    # Serves the wallet directory's ORDER BY created_at, id without a sort.
    add_index :wallets, %i[created_at id]
  end
end
