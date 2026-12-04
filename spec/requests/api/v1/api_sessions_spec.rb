require "swagger_helper"

RSpec.describe "Developer Login", type: :request do
  let(:password) { "LabPassword123456!" }
  let!(:developer) do
    ApiDeveloper.create!(name: "spec_developer", password: password)
  end

  path "/api/v1/api_sessions" do
    post "Developer login" do
      tags "Authentication"
      security []
      consumes "application/json"
      produces "application/json"
      parameter name: :credentials, in: :body, required: true,
        schema: {
          type: :object,
          properties: {
            api_developer: {
              type: :object,
              properties: {
                name: { type: :string, example: "marketplace_frontend" },
                password: { type: :string, format: :password }
              },
              required: %w[name password]
            }
          },
          required: %w[api_developer]
        }

      response "201", "Login successful" do
        let(:credentials) do
          { api_developer: { name: developer.name, password: password } }
        end
        schema type: :object,
          properties: {
            token: { type: :string },
            token_type: { type: :string },
            expires_at: { type: :string, format: "date-time" },
            developer: { type: :object },
            session: { type: :object }
          },
          required: %w[token token_type expires_at developer session]

        run_test! do |response|
          expect(JSON.parse(response.body)["token"]).to be_present
        end
      end

      response "401", "Invalid credentials" do
        let(:credentials) do
          { api_developer: { name: developer.name, password: "wrong" } }
        end

        run_test!
      end
    end
  end
end
