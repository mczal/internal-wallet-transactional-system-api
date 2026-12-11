class User < ApplicationRecord
  include HasWallet

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :idempotency_keys, dependent: :destroy

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
end
