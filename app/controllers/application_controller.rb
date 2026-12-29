class ApplicationController < ActionController::Base
  include Authentication

  layout :layout

  before_action :normalize_seo_query_params
  before_action :before_init
  helper_method :default_meta_tags, :seo_noindex?

  def before_init
    # 저장/수정 완료 메시지에 쓰는 게시판 이름
    @controller_name ||= t("activerecord.models.#{controller_name.singularize}", default: '')
    @aside_blog_categories = BlogCategory.where(enable: true)
    @tags = Blog.tag_counts_on(:tags, limit: 20, order: "taggings_count desc")
  end

  def default_meta_tags
    meta_title       = @title.presence || t(:default_title)
    # 2페이지부터는 제목이 1페이지와 겹치지 않도록 페이지 번호를 붙임
    meta_title       = "#{meta_title} #{t('ui.page_suffix', page: params[:page].to_i)}" if action_name == 'index' && params[:page].to_i > 1
    meta_description = compose_meta_description.presence || t(:meta_description)
    meta_image       = absolute_seo_url(@meta_image.presence || t(:meta_image))
    canonical        = @meta_url.presence || canonical_url_for_current_page
    og_title         = @og_title.presence || meta_title
    og_type          = @meta_type.presence || 'website'

    tags = {
      site: t(:application_name),
      title: meta_title,
      description: meta_description,
      separator: t(:title_separator),
      reverse: true,
      canonical: canonical,
      noindex: seo_noindex?,
      follow: true,
      viewport: 'width=device-width, initial-scale=1',
      og: {
        title: og_title,
        description: meta_description,
        url: canonical,
        image: meta_image,
        type: og_type,
        site_name: t(:application_name),
        locale: og_locale
      },
      twitter: {
        card: 'summary_large_image',
        title: og_title,
        description: meta_description,
        image: meta_image
      }
    }

    if og_type == 'article'
      tags[:article] = {
        published_time: @meta_published_at&.iso8601,
        modified_time: @meta_modified_at&.iso8601
      }.compact
    end

    tags
  end

  # HTML/줄바꿈이 섞인 본문을 meta description 용 평문으로 변환
  def seo_text(value, length: 160)
    return nil if value.blank?

    text = value.respond_to?(:to_plain_text) ? value.to_plain_text : value.to_s
    text = helpers.plain_text(text).squish
    text.truncate(length, separator: ' ', omission: '…')
  end
  helper_method :seo_text

  # 설명이 너무 짧으면(검색 결과 요약으로 부족) 보충 문장(@meta_description_more)을 이어 붙여 80~160자 정도로 만든다
  META_DESCRIPTION_MIN = 70
  def compose_meta_description
    main = seo_text(@meta_description, length: 1000)
    return seo_text(main) if main.blank? || main.length >= META_DESCRIPTION_MIN

    more = seo_text(@meta_description_more, length: 1000)
    return main if more.blank?
    return seo_text(more) if more.start_with?(main) # 본문이 설명으로 시작하는 경우 중복 방지

    joiner = main.match?(/[.!?。…]\z/) ? ' ' : '. '
    seo_text("#{main}#{joiner}#{more}")
  end

  # 상대경로(/images/..)나 프로토콜 생략 URL(//host/..)을 절대 URL 로 변환
  def absolute_seo_url(url)
    return nil if url.blank?

    url = url.to_s
    return url if url.start_with?('http://', 'https://')
    return "https:#{url}" if url.start_with?('//')

    "#{t(:site_full_url)}/#{url.sub(%r{\A/+}, '')}"
  end
  helper_method :absolute_seo_url

  # og:image 용 URL: 1200x630 og 버전이 있으면 그것을, 아직 없으면(기존 업로드) large_thumb 을 사용
  # 존재 여부 확인은 fog(Azure) 에서 원격 요청이 되므로 캐시
  def og_image_url_for(uploader)
    return nil if uploader.blank?
    return uploader.large_thumb.url unless uploader.respond_to?(:og)

    og = uploader.og
    key = "og_image_exists/#{og.path}"
    exists = Rails.cache.read(key)
    if exists.nil?
      exists = begin
        og.file.present? && og.file.exists?
      rescue StandardError
        false
      end
      # 있으면 오래, 없으면(아직 생성 전) 짧게 캐시
      Rails.cache.write(key, exists, expires_in: exists ? 1.day : 10.minutes)
    end
    exists ? og.url : uploader.large_thumb.url
  end

  # 리치텍스트 본문의 첫 번째 이미지 주소
  def first_image_url_in(content)
    return nil if content.blank?

    html = content.respond_to?(:body) ? content.body.to_html : content.to_s
    Nokogiri::HTML.fragment(html).at_css('img[src]')&.[]('src').presence
  end

  def og_locale
    { 'ko' => 'ko_KR', 'en' => 'en_US', 'zh-CN' => 'zh_CN' }[I18n.locale.to_s] || 'ko_KR'
  end

  # 내부 링크에 locale 유지
  # 단, 기본 언어는 URL에 붙이지 않음
  def default_url_options(options = {})
    opts = options ? options.dup : {}

    locale = I18n.locale.to_s
    if locale != I18n.default_locale.to_s
      opts[:locale] ||= locale
    end

    opts
  end

  def layout
    if params[:no_layout]
      false
    else
      'application'
    end
  end

  protected

  # 언어는 주소의 ?locale= 로만 정한다. 없거나 지원하지 않는 값이면 기본 언어(ko)
  # rescue_from 에서 처리하는 안내 문구까지 같은 언어로 나오도록 process_action 전체를 감싼다
  def process_action(*)
    requested = params[:locale].to_s
    locale = I18n.available_locales.find { |l| l.to_s == requested } || I18n.default_locale
    I18n.with_locale(locale) { super }
  end

  # 기본 locale 제거 + page=1 제거
  # 예:
  # /products?locale=ko&page=2 -> /products?page=2
  # /products?page=1&locale=en -> /products?locale=en
  def normalize_seo_query_params
    clean = request.query_parameters.deep_dup
    changed = false

    # 기본 locale 제거
    #    if clean["locale"].to_s == I18n.default_locale.to_s
    #  clean.delete("locale")
    #  changed = true
    #end

    # page=1 제거
    if clean["page"].to_s == "1"
      clean.delete("page")
      changed = true
    end

    return unless changed

    uri = URI.parse(request.path)
    uri.query = clean.to_query.presence

    redirect_to uri.to_s, status: :moved_permanently
  end

  # 공통 noindex 규칙
  # 필요하면 각 컨트롤러에서 override 가능
  #
  # - 페이지네이션(page=2..)·카테고리 목록은 고유 콘텐츠이므로 색인 허용(self canonical)
  # - 상세 페이지에 붙은 추적용 파라미터(page, blog_category_id 등)는 canonical 로 정리되므로 noindex 하지 않음
  # - 로그인/회원가입/작성·수정 폼, 검색·정렬 결과, 레이아웃 없는 조각 페이지는 noindex
  def seo_noindex?
    return @seo_noindex unless @seo_noindex.nil?
    return true unless request.get? || request.head?
    return true if controller_path.start_with?('users/', 'admins/')
    return true if %w[new edit popup].include?(action_name)
    return true if params[:no_layout].present?

    if controller_name == "tags"
      tag = ActsAsTaggableOn::Tag.find_by(name: params[:tag])

      return true if tag.blank?
      return true if tag.taggings_count.to_i < 5
    end

    noindex_keys = %w[sort order q search search_type keyword list_type per view tab utf8]
    (request.query_parameters.keys.map(&:to_s) & noindex_keys).any?
  end

  # canonical 에는 목록 페이지의 page(2 이상)와 카테고리 파라미터만 허용
  # 나머지 sort/filter/q/locale 등은 제거
  def canonical_url_for_current_page
    allowed = {}

    if action_name == 'index'
      allowed[:blog_category_id]    = params[:blog_category_id].to_i    if controller_name == 'blogs'     && params[:blog_category_id].present?
      allowed[:gallery_category_id] = params[:gallery_category_id].to_i if controller_name == 'galleries' && params[:gallery_category_id].present?
      allowed[:faq_category_id]     = params[:faq_category_id].to_i     if controller_name == 'faqs'      && params[:faq_category_id].present?

      page = params[:page].to_i
      allowed[:page] = page if page > 1
    end

    "#{t(:site_full_url)}#{request.path}#{allowed.present? ? "?#{allowed.to_query}" : ''}"
  end

  def current_ability
    @current_ability ||= UserAbility.new(current_user)
  end

  rescue_from CanCan::AccessDenied do |exception|
    respond_to do |format|
      format.html do
        if user_signed_in?
          redirect_to root_path, alert: t(:no_permission)
        else
          redirect_to new_user_session_path, notice: t(:login_first)
        end
      end
      format.any { head :forbidden }
    end
  end

  def verify_turnstile
    token = params["cf-turnstile-response"]
    return false if token.blank?

    uri = URI("https://challenges.cloudflare.com/turnstile/v0/siteverify")
    response = Net::HTTP.post_form(uri, {
      "secret" => ENV["TURNSTILE_SECRET_KEY"],
      "response" => token,
      "remoteip" => request.remote_ip
    })

    json = JSON.parse(response.body)
    json["success"] == true
  end

  # 숨김(enable=false) 글은 관리자 외에는 404
  def ensure_visible!(record)
    raise ActiveRecord::RecordNotFound unless record.enable || admin_signed_in?
  end

  # 범위를 벗어난 페이지(?page=999)는 빈 목록 대신 404
  def ensure_page_exists!(records)
    raise ActiveRecord::RecordNotFound if params[:page].to_i > 1 && records.empty?
  end
end

