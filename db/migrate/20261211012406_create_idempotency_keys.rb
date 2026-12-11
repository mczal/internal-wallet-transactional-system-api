class CreateIdempotencyKeys < ActiveRecord::Migration[8.1]
  def change
    create_table :idempotency_keys, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid, index: false
      t.string :key, null: false
      t.string :request_digest, null: false
      # Filled in the same transaction that claims the key, so committed rows
      # always have them. json, not jsonb, keeps the body exactly as sent.
      t.integer :response_status
      t.json :response_body

      t.timestamps

      t.index %i[user_id key], unique: true
    end
  end
end
