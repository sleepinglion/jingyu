ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# 테스트에서 올린 사진이 개발용 public/uploads 를 덮어쓰거나 지우지 않도록 분리
TEST_UPLOAD_ROOT = Rails.root.join("tmp/test_public").to_s
CarrierWave.configure { |config| config.root = TEST_UPLOAD_ROOT }
Minitest.after_run { FileUtils.rm_rf(TEST_UPLOAD_ROOT) }

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
