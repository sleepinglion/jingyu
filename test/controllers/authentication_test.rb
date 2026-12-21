require "test_helper"

# 로그인, 가입, 회원정보 수정, 탈퇴. 모두 실제 화면과 같은 요청으로 확인한다
class AuthenticationTest < ActionDispatch::IntegrationTest
  setup do
    @user  = create_user("member")
    @admin = create_user("boss", admin: true)
  end

  test "login, tracking and logout" do
    get "/users/login"
    assert_response :success
    login @user, email: "  MEMBER@example.com "
    assert_redirected_to "/"
    assert flash[:notice].present?
    assert_logged_in
    @user.reload
    assert_equal 1, @user.sign_in_count
    assert_not_nil @user.current_sign_in_at
    assert_equal "127.0.0.1", @user.current_sign_in_ip

    get "/users/login"
    assert_redirected_to "/"

    delete "/users/logout"
    assert_redirected_to "/"
    assert_logged_out
  end

  test "wrong password and unknown email fail the same way" do
    [[@user.email, "wrong"], ["nobody@example.com", "password123"], ["", ""]].each do |email, password|
      post "/users/login", params: { user: { email: email, password: password } }
      assert_redirected_to "/users/login"
      assert_match "로그인 실패", flash[:alert]
      assert_logged_out
    end
  end

  test "admin login form" do
    post "/users/login", params: { admin_login: true, user: { email: @admin.email, password: "wrong" } }
    assert_redirected_to "/admins/login"
    post "/users/login", params: { admin_login: true, user: { email: @admin.email, password: "password123" } }
    assert_redirected_to "/admin"
    get "/admin"
    assert_response :success
    delete "/admins/logout"
    assert_redirected_to "/admins/login"
    get "/admin"
    assert_redirected_to "/admins/login"
  end

  test "normal members cannot open admin" do
    post "/users/login", params: { admin_login: true, user: { email: @user.email, password: "password123" } }
    assert_redirected_to "/"
    get "/admin"
    assert_redirected_to "/admins/login"
  end

  test "guests are sent to login" do
    get "/questions/new"
    assert_redirected_to "/users/login"
    assert flash[:alert].present?
    get "/questions/new", as: :json
    assert_response :unauthorized
    get "/users/edit"
    assert_redirected_to "/users/login"
  end

  test "remember me keeps the login after the browser closes" do
    login @user
    assert_empty persistent_cookies
    delete "/users/logout"
    login @user, remember_me: "1"
    assert_not_empty persistent_cookies
  end

  test "sign up logs in" do
    get "/users/new"
    assert_response :success
    assert_difference("User.count", 1) do
      post "/users", params: { user: { nickname: "새회원", email: "New@Example.com", password: "abcd", description: "소개" } }
    end
    assert_redirected_to "/"
    assert_logged_in
    assert_equal "new@example.com", User.order(:id).last.email
    assert_not User.order(:id).last.admin?
  end

  test "sign up validation" do
    [{ password: "abc" }, { password: "" }, { email: "bad" }, { email: "" }, { email: "MEMBER@example.com" }, { nickname: "" }].each do |bad|
      assert_no_difference("User.count", bad.inspect) do
        post "/users", params: { user: { nickname: "이름", email: "x@example.com", password: "abcd", admin: true }.merge(bad) }
      end
      assert_response :unprocessable_content
      assert_select "#error_explanation li"
    end
  end

  test "profile changes need the password only for email or password" do
    login @user
    get "/users/edit"
    assert_response :success

    update_account nickname: "바뀐이름", email: @user.email, password: "", password_confirmation: "", current_password: ""
    assert_redirected_to "/users/edit"
    assert_equal "바뀐이름", @user.reload.nickname

    update_account email: "changed@example.com", current_password: ""
    assert_response :unprocessable_content
    update_account password: "newpass1", password_confirmation: "newpass1", current_password: "wrong"
    assert_response :unprocessable_content
    assert_select "#error_explanation li", /현재 ?비밀번호/
    update_account password: "newpass1", password_confirmation: "other", current_password: "password123"
    assert_response :unprocessable_content
    assert_equal "member@example.com", @user.reload.email

    update_account email: "changed@example.com", current_password: "password123"
    assert_redirected_to "/users/edit"
    assert_equal "changed@example.com", @user.reload.email
  end

  test "changing the password logs out other devices only" do
    other = open_session
    other.post "/users/login", params: { user: { email: @user.email, password: "password123" } }
    other.get "/users/edit"
    other.assert_response :success

    login @user
    update_account password: "newpass1", password_confirmation: "newpass1", current_password: "password123"
    assert_redirected_to "/users/edit"
    assert_logged_in
    other.get "/users/edit"
    other.assert_response :redirect

    delete "/users/logout"
    login @user, password: "newpass1"
    assert_logged_in
  end

  test "account deletion" do
    login @user
    assert_difference("User.count", -1) { delete "/users" }
    assert_redirected_to "/"
    assert_logged_out
  end

  test "json never contains secrets" do
    json = @user.to_json
    assert_no_match(/\$2a\$|password|digest|sign_in_ip/, json)
    assert_match "member@example.com", json
  end

  private

  def login(user, email: user.email, password: "password123", **extra)
    post "/users/login", params: { user: { email: email, password: password, **extra } }
  end

  def update_account(**attributes)
    patch "/users", params: { user: attributes }
  end

  def assert_logged_in
    get "/users/edit"
    assert_response :success
  end

  def assert_logged_out
    get "/users/edit"
    assert_redirected_to "/users/login"
  end

  def persistent_cookies
    Array(response.headers["Set-Cookie"]).flat_map { |c| c.split("\n") }.grep(/expires=/i).reject { |c| c.include?("1970") }
  end

  def create_user(name, admin: false)
    user = User.new(nickname: name, email: "#{name}@example.com", password: "password123")
    user.admin = admin
    user.save!
    user
  end
end
