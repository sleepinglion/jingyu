# Rails 기본 기능(has_secure_password, 서명 쿠키, sessions 테이블)으로 만든 로그인
module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :current_user, :user_signed_in?, :current_admin, :admin_signed_in?
  end

  private

  def current_user
    resume_session&.user
  end

  def user_signed_in?
    current_user.present?
  end

  def current_admin
    current_user if admin_signed_in?
  end

  def admin_signed_in?
    user_signed_in? && current_user.admin?
  end

  def authenticate_user!
    return if user_signed_in?

    respond_to do |format|
      format.html { redirect_to new_user_session_path, alert: t("auth.unauthenticated") }
      format.any { render json: { error: t("auth.unauthenticated") }, status: :unauthorized }
    end
  end

  def authenticate_admin!
    redirect_to new_admin_session_path, alert: "관리자 로그인이 필요합니다." unless admin_signed_in?
  end

  # 로그인한 사람은 로그인, 가입 화면을 볼 필요가 없음
  def require_guest
    redirect_to root_path, alert: t("auth.already_authenticated") if user_signed_in?
  end

  def resume_session
    Current.session ||= Session.active.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
  end

  def start_session_for(user, remember: false)
    reset_session # 로그인 전 세션 ID 를 계속 쓰지 않도록 새로 발급
    user.sessions.expired.delete_all
    user.track_sign_in(request.remote_ip)
    Current.session = user.sessions.create!(ip_address: request.remote_ip, user_agent: request.user_agent.to_s.first(255))
    cookies.signed[:session_id] = {
      value: Current.session.id, httponly: true, same_site: :lax,
      expires: (Session::LIFETIME.from_now if remember)
    }.compact
  end

  def terminate_session
    resume_session&.destroy
    Current.session = nil
    cookies.delete(:session_id)
    reset_session
  end
end
