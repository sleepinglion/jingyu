class Users::SessionsController < ApplicationController
  layout 'login'

  before_action :require_guest, only: [:new, :create]
  before_action { @title = t(:login) }
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to login_path_for_form, alert: t("auth.too_many_attempts") }

  def new
  end

  def create
    login = params.fetch(:user, {}).permit(:email, :password, :remember_me)
    user = User.authenticate_by(email: login[:email].to_s, password: login[:password].to_s) if login[:password].present?

    if user
      start_session_for user, remember: login[:remember_me] == "1"
      redirect_to after_login_path_for(user), notice: t("auth.signed_in"), status: :see_other
    else
      redirect_to login_path_for_form, alert: "로그인 실패했습니다. 다시 시도해주세요.", status: :see_other
    end
  end

  def destroy
    terminate_session
    redirect_to after_logout_path, notice: t("auth.signed_out"), status: :see_other
  end

  private

  def admin_login?
    params[:admin_login].present?
  end

  def login_path_for_form
    admin_login? ? new_admin_session_path : new_user_session_path
  end

  def after_login_path_for(user)
    admin_login? && user.admin? ? admin_root_path : root_path
  end

  def after_logout_path
    root_path
  end
end
