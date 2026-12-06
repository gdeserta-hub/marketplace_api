require "swagger_helper"

RSpec.describe "Protected API Developers", type: :request do
  let(:password) { "LabPassword123456!" }
  let!(:developer) do
    ApiDeveloper.create!(name: "spec_developer", password: password)
  end
  let(:dummy_request) do
    instance_double("ActionDispatch::Request", remote_ip: "127.0.0.1", user_agent: "RSpec")
  end
  let!(:issued_session) do
    ApiAuth::DeveloperTokenIssuer.call(
      api_developer: developer,
      request: dummy_request
    )
  end
  let(:Authorization) { "Bearer #{issued_session[:token]}" }

  path "/api/v1/api_developers" do
    get "Current developer account" do
      tags "API Developers"
      security [ bearer_auth: [] ]
      produces "application/json"
      parameter name: :Authorization, in: :header, type: :string, required: true

      response "200", "Successful" do
        run_test! do |response|
          expect(response.body).not_to include("password_digest")
          body = JSON.parse(response.body)
          expect(body.first["name"]).to eq(developer.name)
        end
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid.token.here" }
        run_test!
      end
    end
  end

  path "/api/v1/api_developers/{id}" do
    parameter name: :id, in: :path, type: :integer, required: true

    get "Find API developer by ID" do
      tags "API Developers"
      security [ bearer_auth: [] ]
      produces "application/json"
      parameter name: :Authorization, in: :header, type: :string, required: true

      response "200", "Developer found" do
        let(:id) { developer.id }
        run_test! do |response|
          expect(response.body).not_to include("password_digest")
          body = JSON.parse(response.body)
          expect(body["id"]).to eq(developer.id)
          expect(body["name"]).to eq(developer.name)
        end
      end

      response "404", "Developer not found" do
        let(:id) { 999_999 }
        run_test!
      end

      response "401", "Unauthorized" do
        let(:id) { developer.id }
        let(:Authorization) { "Bearer invalid.token.here" }
        run_test!
      end
    end
  end
end
