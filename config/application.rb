require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

# omniauth-rails_csrf_protection 이 Rails 8.1 에서 ActionController::Base 를 오토로더보다 먼저 로드해서
# impressionist 2.0.0 이 자기 컨트롤러 모듈을 찾지 못한다. 그래서 직접 먼저 로드한다
require Impressionist::Engine.root.join("app/controllers/impressionist_controller").to_s

module Jingyu
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])
    config.time_zone = 'Seoul'

    # .env 에 아래 값이 모두 있을 때만 Azure 저장소를 쓴다. 없으면 업로드와 화면 파일을 서버에 둔다
    config.x.azure_storage = Rails.env.production? &&
      %w[FOG_PROVIDER FOG_DIRECTORY AZURE_STORAGE_ACCOUNT_NAME AZURE_STORAGE_ACCESS_KEY].all? { |key| ENV[key].present? }

    # The default locale is :en and all translations from config/locales/*.rb,yml are auto loaded.
    #config.i18n.load_path += Dir[Rails.root.join('locales', '*.{rb,yml}').to_s]

    config.i18n.available_locales = [:ko, :en, :'zh-CN']

    config.i18n.default_locale = :ko
    config.i18n.fallbacks = [:ko]

    config.i18n.enforce_available_locales = true

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
