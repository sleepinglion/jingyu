key = "jingyu_session"

if Rails.env.production?
  session_url = 'redis://127.0.0.1:6379/1/session'
  secure = Rails.env.production?

  # domain 은 지정하지 않는다: 접속한 주소에만 쿠키가 저장되어 어느 도메인에서나 동작한다
  Rails.application.config.session_store :redis_store,
                                         url: session_url,
                                         expire_after: nil,
                                         key: key,
                                         threadsafe: true,
                                         secure: secure,
                                         same_site: :lax,
                                         httponly: true
else
  Rails.application.config.session_store :cookie_store,  key: key, expire_after: nil
end