module Api
  module V1
    class ApiDevelopersController < ApplicationController
      before_action :authenticate_api_developer!

      def index
        render json: [ developer_json(current_api_developer) ]
      end

      def show
        unless params[:id].to_s == current_api_developer.id.to_s
          return render json: { error: "Developer not found" }, status: :not_found
        end

        render json: developer_json(current_api_developer)
      end
    end
  end
end
