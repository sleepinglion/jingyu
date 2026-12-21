require "test_helper"

class PasswordResetAndSocialLoginTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper
  include ActiveJob::TestHelper

  setup do
    @user = User.create!(nickname: "회원", email: "member@example.com", password: "password123")
    OmniAuth.config.test_mode = true
  end

  teardown do
    OmniAuth.config.test_mode = false
    OmniAuth.config.mock_auth.clear
  end

  test "reset by mail, link works once" do
    get "/users/password/new"
    assert_response :success
    other = @user.sessions.create!
    perform_enqueued_jobs { post "/users/password", params: { user: { email: " Member@example.com" } } }
    assert_redirected_to "/users/login"

    mail = ActionMailer::Base.deliveries.last
    assert_equal ["member@example.com"], mail.to
    link = mail.html_part.body.to_s[/href="([^"]+)"/, 1]
    get link
    assert_response :success
    token = css_select("input[name=reset_password_token]").first["value"]

    put "/users/password", params: { reset_password_token: token, user: { password: "newpass1", password_confirmation: "nope" } }
    assert_response :unprocessable_content
    put "/users/password", params: { reset_password_token: token, user: { password: "", password_confirmation: "" } }
    assert_response :unprocessable_content
    put "/users/password", params: { reset_password_token: token, user: { password: "newpass1", password_confirmation: "newpass1" } }
    assert_redirected_to "/"
    assert User.authenticate_by(email: "member@example.com", password: "newpass1")
    assert_not Session.exists?(other.id)
    get "/users/edit"
    assert_response :success

    delete "/users/logout"
    get link
    assert_redirected_to "/users/password/new"
  end

  test "expired and bad links are refused, unknown email gives the same answer" do
    token = @user.password_reset_token
    travel(7.hours) { get "/users/password/edit", params: { reset_password_token: token } }
    assert_redirected_to "/users/password/new"
    put "/users/password", params: { reset_password_token: "bad", user: { password: "newpass1" } }
    assert_redirected_to "/users/password/new"

    assert_no_enqueued_emails { post "/users/password", params: { user: { email: "nobody@example.com" } } }
    unknown = flash[:notice]
    post "/users/password", params: { user: { email: @user.email } }
    assert_equal unknown, flash[:notice]
  end

  test "social login creates a member once, then logs in" do
    AuthenticationProvider.create!(name: "github")
    mock "github", uid: "77", name: "깃헙회원", email: nil
    assert_difference("User.count", 1) { social_login "github" }
    assert_redirected_to "/"
    get "/users/edit"
    assert_response :success
    delete "/users/logout"
    assert_no_difference("User.count") { social_login "github" }
    get "/users/edit"
    assert_response :success
  end

  test "social login with an email already in use is refused" do
    AuthenticationProvider.create!(name: "github")
    mock "github", uid: "78", name: "다른사람", email: @user.email
    assert_no_difference("User.count") { social_login "github" }
    assert_redirected_to "/users/new"
    get "/users/edit"
    assert_redirected_to "/users/login"
  end

  test "failed social login goes back to login" do
    OmniAuth.config.mock_auth[:github] = :invalid_credentials
    social_login "github"
    assert_redirected_to "/users/login"
    assert flash[:alert].present?
  end

  test "login lasts a month at most and forged cookies do not work" do
    sign_in @user
    travel(29.days) { get "/users/edit"; assert_response :success }
    travel(32.days) { get "/users/edit"; assert_redirected_to "/users/login" }
    cookies[:session_id] = @user.sessions.last.id.to_s
    get "/users/edit"
    assert_redirected_to "/users/login"
  end

  private

  def mock(provider, uid:, name:, email:)
    OmniAuth.config.mock_auth[provider.to_sym] =
      OmniAuth::AuthHash.new(provider: provider, uid: uid, info: { name: name, email: email }, credentials: { token: "t" })
  end

  def social_login(provider)
    get "/users/auth/#{provider}"
    follow_redirect!
  end
end
