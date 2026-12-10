# Demo data for local development. There is no sign-up, so these are the
# accounts to sign in with. Idempotent: safe to run any number of times.
# Never seeded elsewhere, because the demo password is public.
return unless Rails.env.development?

demo_password = "password"

[ [ "Jane Doe", "jane@example.com" ], [ "John Doe", "john@example.com" ] ].each do |name, email|
  user = User.find_or_create_by!(email: email) do |new_user|
    new_user.name = name
    new_user.password = demo_password
  end
  user.wallet.deposit(1_000) if user.balance.zero?
end

Team.find_or_create_by!(name: "Engineering")

[ [ "RELIANCE", "Reliance Industries" ], [ "TCS", "Tata Consultancy Services" ] ].each do |symbol, name|
  Stock.find_or_create_by!(symbol: symbol) { |stock| stock.name = name }
end
