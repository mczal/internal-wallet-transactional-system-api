module UserHelpers
  USER_PASSWORD = "correct-horse-battery"

  def create_user(name: "Jane", email: "#{name.downcase}@example.com")
    User.create!(name: name, email: email, password: USER_PASSWORD)
  end
end

RSpec.configure do |config|
  config.include UserHelpers
end
