module Api
  module V1
    class ApiSessionsController < ApplicationController
      before_action :authenticate_api_developer!, except: :create
      before_action :set_session, only: %i[show destroy]

      rescue_from ActiveRecord::RecordNotFound do
        render json: { error: "Session not found" }, status: :not_found
      end

      def create
        credentials = params.require(:api_developer).permit(:name, :password)
        developer = ApiDeveloper.find_by(name: credentials[:name])
        return unauthorized unless developer

        result = developer.with_lock do
          if developer.authenticate(credentials[:password].to_s)
            ApiAuth::DeveloperTokenIssuer.call(api_developer: developer, request: request)
          end
        end
        return unauthorized unless result

        render json: {
          token: result[:token],
          token_type: "Bearer",
          expires_at: result[:expires_at],
          developer: developer_json(developer),
          session: session_json(result[:session])
        }, status: :created
      end

      def index
        sessions = current_api_developer.api_sessions.recent
        render json: sessions.map { |s| session_json(s) }
      end

      def show
        render json: session_json(@session)
      end

      def destroy
        @session.destroy!
        render json: { message: "Session revoked" }
      end

      def logout
        current_api_session.destroy!
        render json: { message: "Logged out" }
      end

      private

      def set_session
        @session = current_api_developer.api_sessions.find(params[:id])
      end
    end
  end
end
