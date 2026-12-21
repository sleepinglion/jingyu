require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "boss@example.com", nickname: "boss", password: "password123", admin: true)
    @member = User.create!(email: "member@example.com", nickname: "member", password: "password123")
    @blog_category = BlogCategory.create!(user: @admin, title: "블로그분류")
    @gallery_category = GalleryCategory.create!(title: "사진분류")
    sign_in @admin
  end

  test "업로드 경로가 개발용과 분리되어 있다" do
    assert_equal TEST_UPLOAD_ROOT, GalleryUploader.root.to_s
    assert_equal TEST_UPLOAD_ROOT, BlogPictureUploader.root.to_s
  end

  test "공지 질문 방명록 작성 수정 삭제" do
    { notice: Notice, question: Question, guest_book: GuestBook }.each do |key, model|
      get polymorphic_path([:new, :admin, key])
      assert_response :success, key

      assert_difference("#{model}.count") do
        post polymorphic_path([:admin, model]), params: { key => { title: "관리자가쓴글", content: "본문입니다", count: 5 } }
      end
      record = model.order(:id).last
      assert_redirected_to polymorphic_path([:admin, record])
      assert_equal @admin.id, record.user_id
      assert_equal "본문입니다", record.content.to_plain_text

      record.update_column(:user_id, @member.id)
      [[:edit, :admin, record], [:admin, record], [:admin, model]].each do |target|
        get polymorphic_path(target)
        assert_response :success, target.inspect
      end

      patch polymorphic_path([:admin, record]), params: { key => { title: "고친글입니다", content: "고친본문", enable: "0" } }
      assert_redirected_to polymorphic_path([:admin, record])
      record.reload
      assert_equal ["고친글입니다", "고친본문", false, @member.id],
                   [record.title, record.content.to_plain_text, record.enable, record.user_id]

      patch polymorphic_path([:admin, record]), params: { key => { title: "" } }
      assert_response :unprocessable_content
      assert_difference("#{model}.count", -1) { delete polymorphic_path([:admin, record]) }
      assert_redirected_to polymorphic_path([:admin, model])
    end
  end

  test "사진첩 작성 수정 삭제" do
    get new_admin_gallery_path
    assert_response :success
    assert_no_difference("Gallery.count") do
      post admin_galleries_path, params: { gallery: { title: "사진없는글", content: "x", gallery_category_id: @gallery_category.id } }
    end
    assert_response :unprocessable_content

    post admin_galleries_path, params: { gallery: { title: "새사진입니다", content: "설명", gallery_category_id: @gallery_category.id, photo: photo } }
    gallery = Gallery.order(:id).last
    assert_redirected_to admin_gallery_url(gallery)
    assert gallery.photo.path.start_with?(TEST_UPLOAD_ROOT)

    [admin_galleries_path, admin_gallery_path(gallery), edit_admin_gallery_path(gallery)].each do |path|
      get path
      assert_response :success, path
    end

    before = gallery.photo.path
    patch admin_gallery_path(gallery), params: { gallery: { title: "고친사진입니다" } }
    assert_redirected_to admin_galleries_url
    gallery.reload
    assert_equal ["고친사진입니다", before], [gallery.title, gallery.photo.path]
    assert_difference("Gallery.count", -1) { delete admin_gallery_path(gallery) }
  end

  test "블로그를 사진 선택 없이 수정해도 기존 사진이 남는다" do
    post admin_blogs_path, params: { blog: { title: "사진있는글", description: "설명", content: "본문", user_id: @admin.id,
                                             blog_category_id: @blog_category.id, blog_picture_attributes: { picture: photo } } }
    blog = Blog.order(:id).last
    assert_redirected_to admin_blog_path(blog)
    picture = blog.blog_picture
    assert picture

    get edit_admin_blog_path(blog)
    assert_response :success
    [{ id: picture.id }, { id: picture.id, picture: "" }].each do |attributes|
      patch admin_blog_path(blog), params: { blog: { title: "제목만수정", blog_picture_attributes: attributes } }
      assert_redirected_to admin_blog_path(blog)
      assert_equal picture.id, blog.reload.blog_picture&.id
      assert File.exist?(blog.blog_picture.picture.path)
    end

    old_path = picture.reload.picture.path
    patch admin_blog_path(blog), params: { blog: { blog_picture_attributes: { id: picture.id, picture: photo } } }
    assert_not_equal old_path, blog.reload.blog_picture.picture.path
    assert_equal 1, BlogPicture.where(blog_id: blog.id).count

    assert_difference("Blog.count") do
      post admin_blogs_path, params: { blog: { title: "사진없는글", description: "설명", content: "본문", user_id: @admin.id, blog_category_id: @blog_category.id } }
    end
  end

  test "회원 작성 수정 삭제" do
    get admin_users_path
    assert_response :success
    assert_select "a[href=?]", admin_user_path(@member)
    [new_admin_user_path, admin_user_path(@member), edit_admin_user_path(@member)].each do |path|
      get path
      assert_response :success, path
    end

    patch admin_user_path(@member), params: { user: { nickname: "새이름", password: "", password_confirmation: "", admin: "1" } }
    assert_redirected_to admin_user_path(@member)
    @member.reload
    assert_equal "새이름", @member.nickname
    assert @member.valid_password?("password123")
    assert_not @member.admin?

    patch admin_user_path(@member), params: { user: { password: "newpassword1", password_confirmation: "newpassword1" } }
    assert @member.reload.valid_password?("newpassword1")
    patch admin_user_path(@member), params: { user: { nickname: "" } }
    assert_response :unprocessable_content

    post admin_users_path, params: { user: { nickname: "추가회원", email: "new@example.com", password: "password123", password_confirmation: "password123" } }
    user = User.find_by!(email: "new@example.com")
    assert_redirected_to admin_user_path(user)
    assert_difference("User.count", -1) { delete admin_user_path(user) }
  end

  test "분류 작성 수정 삭제" do
    { blog_category: BlogCategory, gallery_category: GalleryCategory }.each do |key, model|
      get polymorphic_path([:new, :admin, key])
      assert_response :success, key
      post polymorphic_path([:admin, model]), params: { key => { title: "새분류이름" } }
      record = model.order(:id).last
      assert_redirected_to polymorphic_path([:admin, record])
      [[:edit, :admin, record], [:admin, record], [:admin, model]].each do |target|
        get polymorphic_path(target)
        assert_response :success, target.inspect
      end
      patch polymorphic_path([:admin, record]), params: { key => { title: "고친분류" } }
      assert_equal "고친분류", record.reload.title
      assert_difference("#{model}.count", -1) { delete polymorphic_path([:admin, record]) }
    end
  end

  test "일반 회원은 관리자 화면에 들어갈 수 없다" do
    sign_in @member
    [admin_root_path, admin_users_path, admin_notices_path, edit_admin_user_path(@admin)].each do |path|
      get path
      assert_response :redirect, path
    end
    patch admin_user_path(@admin), params: { user: { nickname: "해킹" } }
    assert_equal "boss", @admin.reload.nickname
  end

  private

  def photo
    Rack::Test::UploadedFile.new(Rails.public_path.join("images/btn_google.png"), "image/png")
  end
end
