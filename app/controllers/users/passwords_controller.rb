# 비밀번호를 잊었을 때 메일로 재설정
class Users::PasswordsController < ApplicationController
  layout 'login'

  before_action :require_guest
  before_action { @title = t("auth.forgot_password") }
  before_action :set_user_by_token, only: [:edit, :update]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_user_password_path, alert: t("auth.too_many_attempts") }

  def new
  end

  # 가입된 이메일인지 알 수 없도록 결과는 항상 같은 안내로 보여준다
  def create
    user = User.find_by(email: params.dig(:user, :email).to_s)
    PasswordsMailer.reset(user).deliver_later if user
    redirect_to new_user_session_path, notice: t("auth.reset_instructions"), status: :see_other
  end

  def edit
  end

  def update
    if password_params[:password].blank?
      @user.errors.add(:password, :blank)
      render :edit, status: :unprocessable_content
    elsif @user.update(password_params)
      start_session_for @user
      redirect_to root_path, notice: t("auth.password_updated"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_user_by_token
    @token = params[:reset_password_token].to_s
    @user = User.find_by_password_reset_token(@token)
    redirect_to new_user_password_path, alert: t("auth.invalid_token") unless @user
  end

  def password_params
    params.fetch(:user, {}).permit(:password, :password_confirmation)
  end
end
