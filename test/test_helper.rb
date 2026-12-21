ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# 테스트에서 올린 사진이 개발용 public/uploads 를 덮어쓰거나 지우지 않도록 분리
TEST_UPLOAD_ROOT = Rails.root.join("tmp/test_public").to_s
CarrierWave.configure { |config| config.root = TEST_UPLOAD_ROOT }
Minitest.after_run { FileUtils.rm_rf(TEST_UPLOAD_ROOT) }

# 로그인 화면을 거치지 않고 로그인한 상태로 만든다
module SignInHelper
  def sign_in(user)
    jar = ActionDispatch::TestRequest.create.cookie_jar
    jar.signed[:session_id] = user.sessions.create!.id
    cookies[:session_id] = jar[:session_id]
  end
end
ActiveSupport.on_load(:action_dispatch_integration_test) { include SignInHelper }

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
