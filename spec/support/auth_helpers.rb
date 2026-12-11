module AuthHelpers
  def bearer_header_for(user)
    "Bearer #{user.sessions.create!.token}"
  end
end

RSpec.configure do |config|
  config.include AuthHelpers, type: :request
end
