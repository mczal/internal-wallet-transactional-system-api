require "rails_helper"

RSpec.describe "Root page", type: :request do
  it "links to the API docs" do
    get "/"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/html")
    expect(response.body).to include('href="/api-docs"')
  end
end
