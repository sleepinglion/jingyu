require "test_helper"

class LocaleTest < ActionDispatch::IntegrationTest
  test "locale 파라미터로 언어가 바뀌고 내부 링크에 유지된다" do
    { "en" => ["Jeong Jingyu's Home", "en_US"], "zh-CN" => ["Jeong Jingyu之家", "zh_CN"] }.each do |locale, (name, og_locale)|
      get root_path(locale: locale)
      assert_response :success
      assert_select "html[lang=?]", locale
      assert_select "h1 .brand-name", name
      assert_select "meta[property='og:locale'][content=?]", og_locale
      assert_select "meta[property='og:image'][content$='/images/og_default_intl.jpg']"
      assert_select "nav a[href=?]", "/blogs?locale=#{locale}"
      assert_select ".lang-switch a.active[lang=?]", locale
    end
  end

  test "locale 이 없거나 잘못되면 한국어이고 다음 요청으로 새지 않는다" do
    get root_path(locale: "en")
    ["/", "/?locale=xx", "/?locale[]=en"].each do |path|
      get path
      assert_response :success
      assert_select "html[lang=ko]"
      assert_select "h1 .brand-name", "정진규의 집"
      assert_select "meta[property='og:image'][content$='/images/og_default.jpg']"
    end
  end

  test "글 내용은 한국어뿐이므로 canonical 은 한국어 주소다" do
    get blogs_path(locale: "en")
    assert_select "link[rel=canonical][href='https://www.jingyu.pe.kr/blogs']"
  end

  test "게시판 제목도 선택한 언어로 나온다" do
    # 소개 페이지는 1번 회원(사이트 주인)을 읽는다
    User.find_by(id: 1) || User.create!(id: 1, nickname: "owner", email: "owner@example.com", password: "password123")
    { questions_path(locale: "en") => "Q&A", guest_books_path(locale: "en") => "Guest book", intro_index_path(locale: "en") => "Jeong Jingyu" }.each do |path, title|
      get path
      assert_select "title", /\A#{Regexp.escape(title)} -/
    end
  end

  test "언어 전환 링크는 나머지 파라미터를 유지한다" do
    get questions_path(foo: "1", locale: "en")
    assert_select ".lang-switch a[lang=ko][href='/questions?foo=1']"
    assert_select ".lang-switch a[lang='zh-CN'][href='/questions?foo=1&locale=zh-CN']"
  end

  test "로그인 안내도 선택한 언어로 나오고 간편로그인 주소에는 locale 이 없다" do
    get new_question_path(locale: "en")
    follow_redirect!
    assert_select "html[lang=en]"
    assert_match "You need to sign in", response.body
    assert_select "a.sl-sns-btn[href*=locale]", false
  end

  test "ui 문구는 지원하는 모든 언어에 있다" do
    keys = ->(hash) { hash.flat_map { |k, v| v.is_a?(Hash) ? keys.(v).map { |s| "#{k}.#{s}" } : [k.to_s] } }
    ko = keys.(I18n.t("ui", locale: :ko))
    (I18n.available_locales - [:ko]).each do |locale|
      assert_equal ko.sort, keys.(I18n.t("ui", locale: locale, fallback: true)).sort, locale.to_s
    end
  end
end
