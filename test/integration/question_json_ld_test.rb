require "test_helper"

class QuestionJsonLdTest < ActionDispatch::IntegrationTest
  test "QAPage JSON-LD는 작성자 url과 upvoteCount를 포함한다" do
    author = create_user("author", url: "https://example.com")
    admin = create_user("admin", admin: true)
    question = Question.create!(user: author, title: "질문제목", content: "질문본문")
    root = Comment.build_from(question, admin.id, "답변")
    root.save!
    reply = Comment.build_from(question, author.id, "감사합니다")
    reply.save!
    reply.move_to_child_of(root)

    get question_path(question)
    assert_response :success
    entity = css_select("script[type='application/ld+json']").map { |s| JSON.parse(s.text) }.find { |d| d["@type"] == "QAPage" }["mainEntity"]
    assert_equal "https://example.com", entity["author"]["url"]
    assert_equal 0, entity["upvoteCount"]
    assert_equal 1, entity["answerCount"]
    assert_equal ["답변"], entity["suggestedAnswer"].map { |a| a["text"] }
    answer = entity["suggestedAnswer"].first
    assert_equal "정진규", answer["author"]["name"]
    assert answer["author"]["@id"].end_with?("/#person")
    assert_equal 0, answer["upvoteCount"]
    assert answer["datePublished"].present?
  end

  test "방명록 작성자는 사이트 주인 url 로 표시하지 않는다" do
    guest = create_user("guest")
    guest_book = GuestBook.create!(user: guest, title: "방명록제목", content: "방명록본문")

    get guest_book_path(guest_book)
    assert_response :success
    article = css_select("script[type='application/ld+json']").map { |s| JSON.parse(s.text) }.find { |d| d["@type"] == "Article" }
    assert_equal({ "@type" => "Person", "name" => "guest" }, article["author"])
  end

  private

  def create_user(name, **attributes)
    User.new(nickname: name, email: "#{name}@example.com", password: "password123").tap do |user|
      user.assign_attributes(attributes)
      user.save!
    end
  end
end
