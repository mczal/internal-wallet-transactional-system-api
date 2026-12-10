class CreateWallets < ActiveRecord::Migration[8.1]
  def change
    create_table :wallets, id: :uuid do |t|
      t.references :owner, polymorphic: true, null: false, type: :uuid, index: { unique: true }

      t.timestamps
    end
  end
end
