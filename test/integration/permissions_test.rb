require "test_helper"

class PermissionsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  SECRET = "아무도모르는본문".freeze

  setup do
    @owner = create_user("owner")
    @other = create_user("other")
    @admin = create_user("boss", admin: true)
    category = BlogCategory.create!(user: @admin, title: "테스트분류")
    @secret = Question.create!(user: @owner, title: "비밀제목입니다", content: SECRET, secret: true)
    @open = Question.create!(user: @owner, title: "공개제목입니다", content: "공개본문")
    @guest_book = GuestBook.create!(user: @owner, title: "방명록제목", content: "방명록본문")
    @notice = Notice.create!(user: @admin, title: "공지제목입니다", content: "공지본문")
    @blog = Blog.create!(user: @admin, blog_category: category, title: "블로그제목", description: "설명", content: "본문")
    gallery_category = GalleryCategory.create!(title: "사진분류")
    @gallery_category = gallery_category
  end

  test "비밀글은 작성자와 관리자만 볼 수 있다" do
    get question_path(@secret)
    assert_redirected_to new_user_session_path
    get question_path(@secret, format: :json)
    assert_response :forbidden

    sign_in @other
    get question_path(@secret)
    assert_redirected_to root_path

    [@owner, @admin].each do |user|
      sign_in user
      get question_path(@secret)
      assert_response :success
      assert_includes response.body, SECRET
    end
  end

  test "비밀글 제목은 목록과 홈, JSON에 나오지 않는다" do
    [questions_path, root_path, questions_path(format: :json)].each do |path|
      get path
      assert_response :success
      assert_not_includes response.body, @secret.title
      assert_includes response.body, @open.title
    end
  end

  test "비밀글에는 남이 댓글을 달 수 없다" do
    sign_in @other
    assert_no_difference("Comment.count") do
      post comments_path, params: { comment: { commentable_type: "Question", commentable_id: @secret.id, body: "훔쳐보기" } }
      post comments_path, params: { comment: { commentable_type: "User", commentable_id: @owner.id, body: "이상한 대상" } }
    end
    assert_difference("Comment.count") do
      post comments_path, params: { comment: { commentable_type: "Question", commentable_id: @open.id, body: "안녕" } },
                          headers: { "HTTP_REFERER" => question_url(@open) }
    end
  end

  test "남의 글은 수정 삭제할 수 없다" do
    sign_in @other
    [@open, @guest_book, @notice, @blog].each do |record|
      key = record.model_name.param_key
      get edit_polymorphic_path(record)
      assert_redirected_to root_path
      patch polymorphic_path(record), params: { key => { title: "바뀐제목입니다" } }
      assert_redirected_to root_path
      assert_no_difference("#{record.class}.count") { delete polymorphic_path(record) }
      assert_not_equal "바뀐제목입니다", record.reload.title
      get polymorphic_path(record)
      assert_select "a[href=?]", edit_polymorphic_path(record), count: 0
    end
  end

  test "로그인하지 않으면 수정 삭제할 수 없다" do
    [@open, @guest_book, @notice, @blog].each do |record|
      assert_no_difference("#{record.class}.count") { delete polymorphic_path(record) }
      assert_redirected_to new_user_session_path
    end
  end

  test "작성자는 자기 글을 수정 삭제할 수 있다" do
    sign_in @owner
    [@open, @guest_book].each { |record| assert_can_edit_and_delete(record, @owner) }
  end

  test "관리자는 모든 글을 수정 삭제할 수 있고 작성자는 바뀌지 않는다" do
    sign_in @admin
    [@open, @guest_book].each { |record| assert_can_edit_and_delete(record, @owner) }
    [@notice, @blog].each { |record| assert_can_edit_and_delete(record, @admin) }
  end

  test "회원은 질문과 방명록만 쓸 수 있다" do
    sign_in @other
    post questions_path, params: { question: { title: "새비밀질문", content: "내용", secret: "1", user_id: @owner.id } }
    question = Question.order(:id).last
    assert_redirected_to question_path(question)
    assert question.secret?
    assert_equal @other.id, question.user_id

    post guest_books_path, params: { guest_book: { title: "새방명록글", content: "내용" } }
    assert_redirected_to guest_book_path(GuestBook.order(:id).last)

    assert_no_difference(["Blog.count", "Notice.count", "History.count", "Gallery.count"]) do
      post blogs_path, params: { blog: { title: "몰래쓰기", description: "x", content: "x", blog_category_id: @blog.blog_category_id } }
      post notices_path, params: { notice: { title: "몰래공지", content: "x" } }
      post histories_path, params: { history: { year: "2000", title: "몰래연혁", content: "x" } }
      post galleries_path, params: { gallery: { title: "몰래사진", content: "x" } }
    end
  end

  test "관리자는 공개 화면에서 새 글 폼을 열 수 있다" do
    sign_in @admin
    [new_blog_path, new_notice_path, new_gallery_path, new_history_path].each do |path|
      get path
      assert_response :success, path
    end
  end

  test "SEO 주소 정리" do
    [blogs_path(page: 999), notices_path(page: 999), questions_path(page: 999), guest_books_path(page: 999),
     faqs_path(page: 999), galleries_path(page: 999)].each do |path|
      get path
      assert_response :not_found, path
    end

    get histories_path
    assert_redirected_to intro_index_path
    get faq_categories_path
    assert_redirected_to faqs_path

    15.times { |i| Notice.create!(user: @admin, title: "공지 번호 #{i}", content: "x") }
    get notices_path(page: 2)
    assert_select "title", /공지사항 \(2페이지\)/
    assert_select "link[rel=canonical][href$=?]", "/notices?page=2"
    get notices_path
    assert_select "meta[name=description][content*=?]", "공지사항"
  end

  private

  def create_user(name, admin: false)
    User.create!(email: "#{name}@example.com", nickname: name, password: "password123", admin: admin)
  end

  def assert_can_edit_and_delete(record, author)
    key = record.model_name.param_key
    get polymorphic_path(record)
    assert_select "a[href=?]", edit_polymorphic_path(record)
    get edit_polymorphic_path(record)
    assert_response :success
    patch polymorphic_path(record), params: { key => { title: "고친제목입니다", content: "고친본문" } }
    assert_redirected_to polymorphic_path(record)
    record.reload
    assert_equal "고친제목입니다", record.title
    assert_equal "고친본문", record.content.to_plain_text
    assert_equal author.id, record.user_id
    patch polymorphic_path(record), params: { key => { title: "" } }
    assert_response :unprocessable_content
    assert_difference("#{record.class}.count", -1) { delete polymorphic_path(record) }
  end
end
