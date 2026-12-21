previous_before_request_phase = OmniAuth.config.before_request_phase
OmniAuth.config.before_request_phase = -> (env) do
  # This is just in case there was something else configured before
  previous_before_request_phase.call(env) if previous_before_request_phase

  # Make sure the session cookie's SameSite option is set to `None` so that when
  # Apple does the callback phase with a POST request, we'll get the session cookie.
  #
  # Ideally, I'd check here if this request is going to Apple and not some other
  # Identity Provider where doing this is not necessary. But I'm not sure how to
  # check for that in here.
  env['rack.session.options']['same_site'] = 'None'
  env['rack.session.options']['secure'] = true
end

OmniAuth.config.path_prefix = "/users/auth"
OmniAuth.config.allowed_request_methods = [:post, :get]
OmniAuth.config.silence_get_warning = true
OmniAuth.config.on_failure = ->(env) { Users::OmniauthCallbacksController.action(:failure).call(env) }

Rails.application.config.middleware.use OmniAuth::Builder do
  provider :naver, ENV['NAVER_KEY'], ENV['NAVER_SECRET']
  provider :facebook, ENV['FACEBOOK_APP_ID'], ENV['FACEBOOK_APP_SECRET']
  provider :google_oauth2, ENV['GOOGLE_CLIENT_ID'], ENV['GOOGLE_CLIENT_SECRET']
  provider :twitter, ENV['TWITTER_KEY'], ENV['TWITTER_SECRET'], scope: 'email'
  provider :github, ENV['GITHUB_KEY'], ENV['GITHUB_SECRET']
  provider :apple, ENV['CLIENT_ID'], '', {
    scope: 'email name',
    team_id: ENV['TEAM_ID'],
    key_id: ENV['KEY_ID'],
    pem: ENV['PRIVATE_KEY']
  }
end
