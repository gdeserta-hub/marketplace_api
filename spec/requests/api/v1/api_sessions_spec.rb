require "swagger_helper"

RSpec.describe "API Sessions", type: :request do
  let(:password) { "LabPassword123456!" }
  let!(:developer) do
    ApiDeveloper.create!(name: "spec_developer", password: password)
  end
  let!(:other_developer) do
    ApiDeveloper.create!(name: "other_developer", password: password)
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

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["token"]).to be_present
          expect(body["token_type"]).to eq("Bearer")
          expect(body["developer"]["name"]).to eq(developer.name)
        end
      end

      response "401", "Invalid credentials" do
        let(:credentials) do
          { api_developer: { name: developer.name, password: "WrongPassword123456!" } }
        end

        run_test!
      end
    end

    get "List active developer sessions" do
      tags "Authentication"
      security [ bearer_auth: [] ]
      produces "application/json"
      parameter name: :Authorization, in: :header, type: :string, required: true

      response "200", "Sessions retrieved" do
        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body).to be_an(Array)
          expect(body.map { |s| s["id"] }).to include(issued_session[:session].id)
        end
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid.token.here" }
        run_test!
      end
    end
  end

  path "/api/v1/api_sessions/logout" do
    delete "Logout" do
      tags "Authentication"
      security [ bearer_auth: [] ]
      produces "application/json"
      parameter name: :Authorization, in: :header, type: :string, required: true

      response "200", "Logged out" do
        run_test! do
          expect(ApiSession.exists?(issued_session[:session].id)).to be(false)
        end
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid.token.here" }
        run_test!
      end
    end
  end

  path "/api/v1/api_sessions/{id}" do
    parameter name: :id, in: :path, type: :integer, required: true

    get "Inspect a developer session" do
      tags "Authentication"
      security [ bearer_auth: [] ]
      produces "application/json"
      parameter name: :Authorization, in: :header, type: :string, required: true

      response "200", "Session found" do
        let(:id) { issued_session[:session].id }
        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["id"]).to eq(id)
          expect(body["api_developer_id"]).to eq(developer.id)
        end
      end

      response "404", "Session not found" do
        let(:id) { 999_999 }
        run_test!
      end

      response "401", "Unauthorized" do
        let(:id) { issued_session[:session].id }
        let(:Authorization) { "Bearer invalid.token.here" }
        run_test!
      end
    end

    delete "Revoke a developer session by ID" do
      tags "Authentication"
      security [ bearer_auth: [] ]
      produces "application/json"
      parameter name: :Authorization, in: :header, type: :string, required: true

      response "200", "Session revoked" do
        let(:id) { issued_session[:session].id }
        run_test! do
          expect(ApiSession.exists?(id)).to be(false)
        end
      end

      response "404", "Session not found" do
        let(:id) { 999_999 }
        run_test!
      end

      response "401", "Unauthorized" do
        let(:id) { issued_session[:session].id }
        let(:Authorization) { "Bearer invalid.token.here" }
        run_test!
      end
    end
  end
end
