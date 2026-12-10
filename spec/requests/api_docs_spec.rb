require "rails_helper"

RSpec.describe "API docs", type: :request do
  it "serves the Swagger UI page" do
    get "/api-docs/index.html"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("swagger-ui")
  end

  it "serves the v1 OpenAPI document" do
    get "/api-docs/v1/swagger.yaml"

    expect(response).to have_http_status(:ok)
    document = YAML.safe_load(response.body)
    expect(document).to include("openapi" => "3.0.1", "paths" => a_kind_of(Hash))
  end
end
