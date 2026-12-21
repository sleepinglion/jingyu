# 소셜 로그인. /users/auth/:provider 요청은 OmniAuth 미들웨어가 먼저 처리한다
class Users::OmniauthCallbacksController < ApplicationController
  skip_before_action :verify_authenticity_token # 애플은 POST 로 돌아온다

  # 설정되지 않은 서비스로 요청이 온 경우
  def passthru
    head :not_found
  end

  def create
    auth = request.env["omniauth.auth"]
    return redirect_to(new_user_session_path) unless auth

    provider = AuthenticationProvider.find_by!(name: auth.provider)
    authentication = provider.user_authentications.find_by(uid: auth.uid)

    if authentication&.user
      sign_in_and_go_home authentication.user
    elsif user_signed_in?
      redirect_to new_user_registration_path
    else
      sign_up_with auth, provider
    end
  end

  def failure
    redirect_to new_user_session_path, alert: t("auth.omniauth_failure")
  end

  private

  def sign_up_with(auth, provider)
    user = User.create_from_omniauth(auth)
    if user.persisted?
      UserAuthentication.create_from_omniauth(auth, user, provider)
      sign_in_and_go_home user
    else
      redirect_to new_user_registration_path, alert: user.errors.full_messages.first
    end
  end

  def sign_in_and_go_home(user)
    start_session_for user
    redirect_to root_path
  end
end
