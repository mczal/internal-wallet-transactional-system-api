class SessionsController < ApplicationController
  allow_unauthenticated_access only: :create
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    render json: { error: "Too many sign-in attempts, try again later" }, status: :too_many_requests
  }

  def create
    user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

    if user
      new_session = user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip)
      render json: { token: new_session.token }, status: :created
    else
      render json: { error: "Invalid email or password" }, status: :unauthorized
    end
  end

  def destroy
    Current.session.destroy!
    head :no_content
  end
end
