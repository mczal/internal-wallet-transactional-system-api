class CreateStocks < ActiveRecord::Migration[8.1]
  def change
    create_table :stocks, id: :uuid do |t|
      t.string :symbol, null: false
      t.string :name, null: false

      t.timestamps
    end
    add_index :stocks, :symbol, unique: true
  end
end
