require "test_helper"

class ViewCountTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  BROWSER = "Mozilla/5.0 (X11; Linux x86_64) Chrome/140.0"

  setup do
    # 테스트 기본 캐시는 null_store 라서 중복 방지를 확인할 수 없음
    @original_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    @user = create_user("author")
    @question = Question.create!(user: @user, title: "질문제목", content: "본문")
  end

  teardown { Rails.cache = @original_cache }

  test "every content type counts a view without touching updated_at" do
    category = GalleryCategory.create!(title: "분류")
    blog_category = BlogCategory.create!(user: @user, title: "분류")
    # photo 는 NOT NULL 이라 파일 업로드 없이 바로 넣음
    Gallery.insert!({ title: "사진제목", gallery_category_id: category.id, photo: "a.webp", content: "설명", created_at: Time.current, updated_at: Time.current })
    gallery = Gallery.last
    records = [
      @question, gallery,
      Notice.create!(user: @user, title: "공지제목", content: "본문"),
      GuestBook.create!(user: @user, title: "방명록제목", content: "본문"),
      Blog.create!(user: @user, blog_category: blog_category, title: "블로그", description: "설명", content: "본문"),
      Faq.create!(faq_category: FaqCategory.create!(title: "분류"), title: "자주묻는질문", content: "답변")
    ]
    records.each do |record|
      record.reload
      before = record.updated_at
      assert_difference(-> { record.reload.count }, 1, record.class.name) { view record }
      assert_equal before, record.updated_at
    end
  end

  test "same visitor counts once a day and another visitor counts again" do
    assert_view_difference(1) { 3.times { view @question } }
    assert_view_difference(1) { view @question, ip: "203.0.113.9" }
    travel 25.hours do
      assert_view_difference(1) { view @question }
    end
  end

  test "bots, json, prefetch and admins are not counted" do
    assert_view_difference(0) do
      view @question, agent: "Mozilla/5.0 (compatible; Googlebot/2.1)"
      view @question, agent: "Mozilla/5.0 (compatible; Yeti/1.1; +http://naver.me/spd)"
      view @question, agent: "Mozilla/5.0 (compatible; Daumoa/4.0)"
      get question_path(@question, format: :json), headers: { "User-Agent" => BROWSER }
      get question_path(@question), headers: { "User-Agent" => BROWSER, "Sec-Purpose" => "prefetch" }
      sign_in create_user("admin", admin: true)
      view @question
    end
  end

  test "in-app browsers are real visitors" do
    assert_view_difference(1) { view @question, agent: "Mozilla/5.0 (Linux; Android 15) Chrome/140.0 DaumApps/9.0" }
  end

  test "blocked secret question is not counted" do
    @question.update!(secret: true)
    assert_view_difference(0) { get question_path(@question), headers: { "User-Agent" => BROWSER } }
    assert_response :redirect
  end

  test "list shows the view count" do
    @question.update_columns(count: 4321)
    get questions_path
    assert_match "4321", response.body
  end

  private

  def view(record, agent: BROWSER, ip: "203.0.113.5")
    get polymorphic_path(record), headers: { "User-Agent" => agent, "REMOTE_ADDR" => ip }
    assert_response :success
  end

  def assert_view_difference(number, &block)
    assert_difference(-> { @question.reload.count }, number, &block)
  end

  def create_user(name, admin: false)
    user = User.new(nickname: name, email: "#{name}@example.com", password: "password123")
    user.admin = admin
    user.save!
    user
  end
end
