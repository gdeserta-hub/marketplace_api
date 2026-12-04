class ApplicationController < ActionController::API
  private

  attr_reader :current_api_developer, :current_api_session

  def authenticate_api_developer!
    header = request.headers["Authorization"].to_s
    match = header.match(/\ABearer\s+(\S+)\z/i)
    return unauthorized unless match

    claims = JsonWebToken.decode(match[1])
    return unauthorized unless claims[:typ] == "developer"

    session = ApiSession.active.find_by(
      id: claims[:session_id],
      api_developer_id: claims[:sub],
      jti: claims[:jti]
    )
    return unauthorized unless session

    @current_api_session = session
    @current_api_developer = session.api_developer
  rescue JsonWebToken::DecodeError
    unauthorized
  end

  def unauthorized
    render json: { error: "Unauthorized" }, status: :unauthorized
  end

  def developer_json(developer)
    developer.as_json(only: %i[id name created_at updated_at])
  end

  def session_json(session)
    session.as_json(only: %i[id api_developer_id ip_address expires_at created_at]).merge(
      status: session.active? ? "active" : "expired"
    )
  end
end
