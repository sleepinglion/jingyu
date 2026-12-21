class Users::RegistrationsController < ApplicationController
  before_action :require_guest, only: [:new, :create]
  before_action :authenticate_user!, only: [:edit, :update, :destroy]
  before_action :set_account, only: [:edit, :update]
  before_action(only: [:new, :create]) { @title = t(:new_user) }

  def new
    @user = User.new
    @user.user_pictures.build
  end

  def create
    @user = User.new(sign_up_params)

    if Rails.env.production? && !verify_turnstile
      flash.now[:alert] = "로봇 차단됨"
      render :new, status: :unprocessable_content
    elsif @user.save
      start_session_for @user
      redirect_to root_path, notice: t("auth.signed_up"), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  # 이메일·비밀번호를 바꿀 때만 현재 비밀번호를 확인하고, 나머지(이름·소개·사진 등)는 바로 저장
  def update
    attributes = account_params
    current_password = attributes.delete(:current_password).to_s
    attributes = attributes.except(:password, :password_confirmation) if attributes[:password].blank?

    @user.assign_attributes(attributes)
    @user.password_challenge = current_password if @user.email_changed? || @user.password_digest_changed?

    if @user.save
      redirect_to edit_user_registration_path, notice: t("auth.updated"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    current_user.destroy
    terminate_session
    redirect_to root_path, notice: t("auth.destroyed"), status: :see_other
  end

  private

  # 저장에 실패해도 머리글의 current_user 이름이 바뀌어 보이지 않도록 따로 읽는다
  def set_account
    @user = User.find(current_user.id)
    @title = t(:account_edit_title, default: "회원정보 수정")
  end

  def sign_up_params
    params.require(:user).permit(:nickname, :email, :password, :description, user_pictures_attributes: [:id, :picture, :_destroy])
  end

  def account_params
    params.require(:user).permit(:nickname, :email, :password, :password_confirmation, :current_password, :description, :url,
                                 user_pictures_attributes: [:id, :picture, :_destroy])
  end
end
