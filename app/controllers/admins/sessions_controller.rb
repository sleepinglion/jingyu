# 관리자 로그인 화면. 로그인 처리는 일반 로그인과 같다
class Admins::SessionsController < Users::SessionsController
  layout 'admin/login'

  skip_before_action :require_guest

  private

  def admin_login?
    true
  end

  def after_logout_path
    new_admin_session_path
  end
end
