require "swagger_helper"

RSpec.describe "Protected API", type: :request do
  let!(:developer) do
    ApiDeveloper.create!(name: "spec_dev", password: "LabPassword123456!")
  end
  let!(:session) do
    developer.api_sessions.create!(
      jti: SecureRandom.uuid,
      expires_at: 30.minutes.from_now
    )
  end
  let(:token) do
    JsonWebToken.encode(
      {
        sub: developer.id.to_s,
        typ: "developer",
        jti: session.jti,
        session_id: session.id
      },
      exp: session.expires_at
    )
  end
  let(:Authorization) { "Bearer #{token}" }

  path "/api/v1/api_developers" do
    get "Current developer account" do
      tags "API Developers"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Successful" do
        run_test! do |response|
          expect(JSON.parse(response.body).first.keys).not_to include("password_digest")
        end
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid" }

        run_test!
      end
    end
  end

  path "/api/v1/api_sessions/logout" do
    delete "Logout" do
      tags "Authentication"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Logged out" do
        run_test! do
          expect(ApiSession.exists?(session.id)).to be(false)
        end
      end
    end
  end
end
