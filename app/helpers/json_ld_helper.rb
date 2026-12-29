module JsonLdHelper
  SITE_OWNER_NAME = "정진규".freeze

  # <script type="application/ld+json"> 태그를 안전하게 출력 (</script> 주입 방지)
  def json_ld_script(data)
    return if data.blank?

    content_tag(:script, raw(json_escape(JSON.generate(data))), type: "application/ld+json")
  end

  def json_ld_tag(type = 'website', options: {})
    case type.to_s
    when "organization", "local_business"
      json_ld_person
    else
      {
        "@context": "https://schema.org",
        "@graph": [
          {
            "@type": "WebSite",
            "@id": "#{site_url}/#website",
            "url": "#{site_url}/",
            "name": options[:name] || t(:application_name),
            "description": t(:meta_description),
            "inLanguage": I18n.locale.to_s,
            "publisher": { "@id": "#{site_url}/#person" }
          },
          json_ld_person.except(:"@context")
        ]
      }
    end
  end

  def json_ld_person
    {
      "@context": "https://schema.org",
      "@type": "Person",
      "@id": "#{site_url}/#person",
      "name": SITE_OWNER_NAME,
      "url": "#{site_url}/",
      "image": "#{site_url}/images/intro_large.jpg"
    }
  end

  def json_ld_for_blog(post)
    image = post.blog_picture&.picture.present? ? absolute_seo_url(post.blog_picture.picture.large_thumb.url) : nil

    {
      "@context": "https://schema.org",
      "@type": "BlogPosting",
      "mainEntityOfPage": {
        "@type": "WebPage",
        "@id": blog_url(post)
      },
      "url": blog_url(post),
      "headline": post.title.to_s.truncate(110),
      "description": seo_text(post.description.presence || post.content),
      "image": image || absolute_seo_url(t(:meta_image)),
      "author": json_ld_author(post.user),
      "publisher": json_ld_owner,
      "articleSection": post.blog_category&.title,
      "keywords": post.tags.map(&:name).presence&.join(', '),
      "inLanguage": I18n.locale.to_s,
      "datePublished": post.created_at.iso8601,
      "dateModified": post.updated_at.iso8601
    }.compact
  end

  def json_ld_for_gallery(gallery)
    return nil unless gallery.photo.present?

    {
      "@context": "https://schema.org",
      "@type": "ImageObject",
      "name": gallery.title,
      "caption": gallery.title,
      "description": seo_text(gallery.content),
      "url": gallery_url(gallery),
      "contentUrl": absolute_seo_url(gallery.photo.url),
      "thumbnailUrl": absolute_seo_url(gallery.photo.medium_thumb.url),
      "creator": json_ld_owner,
      "creditText": SITE_OWNER_NAME,
      "copyrightNotice": SITE_OWNER_NAME,
      "datePublished": gallery.created_at.iso8601,
      "dateModified": gallery.updated_at.iso8601
    }.compact
  end

  def json_ld_for_faq_page(faqs)
    return nil if faqs.blank?

    {
      "@context": "https://schema.org",
      "@type": "FAQPage",
      "mainEntity": faqs.map do |faq|
        {
          "@type": "Question",
          "name": faq.title,
          "acceptedAnswer": {
            "@type": "Answer",
            "text": faq.content.to_plain_text.squish
          }
        }
      end
    }
  end

  def json_ld_for_profile
    {
      "@context": "https://schema.org",
      "@type": "ProfilePage",
      "url": intro_index_url,
      "mainEntity": json_ld_person.except(:"@context").merge(
        "jobTitle": "은퇴자",
        "image": "#{site_url}/images/intro_large.jpg"
      )
    }
  end

  def json_ld_for_article(record)
    {
      "@context": "https://schema.org",
      "@type": "Article",
      "headline": (record.try(:title) || record.try(:name)).to_s.truncate(110),
      "description": seo_text(record.try(:content)),
      "image": absolute_seo_url(t(:meta_image)),
      "author": json_ld_author(record.try(:user), fallback: record.try(:name)),
      "datePublished": record.created_at.iso8601,
      "dateModified": record.updated_at.iso8601,
      "mainEntityOfPage": {
        "@type": "WebPage",
        "@id": polymorphic_url(record)
      }
    }.compact
  end

  # 공지사항 단일 Article JSON-LD
  def json_ld_for_notice(notice)
    {
      "@context": "https://schema.org",
      "@type": "Article",
      "headline": notice.title.to_s.truncate(110),
      "image": absolute_seo_url(t(:meta_image)),
      "datePublished": notice.created_at.iso8601,
      "dateModified": notice.updated_at.iso8601,
      "author": json_ld_author(notice.user),
      "mainEntityOfPage": {
        "@type": "WebPage",
        "@id": notice_url(notice)
      },
      "url": notice_url(notice),
      "description": seo_text(notice.content)
    }.compact
  end

  # 목록 JSON-LD (ItemList)
  def json_ld_item_list(records, &url_for_record)
    return nil if records.blank?

    {
      "@context": "https://schema.org",
      "@type": "ItemList",
      "itemListElement": records.each_with_index.map do |record, idx|
        {
          "@type": "ListItem",
          "position": idx + 1,
          "url": url_for_record.call(record),
          "name": record.title
        }
      end
    }
  end

  def json_ld_for_notice_list(notices)
    json_ld_item_list(notices) { |notice| notice_url(notice) }
  end

  def json_ld_for_question_list(questions)
    json_ld_item_list(questions.reject(&:secret?)) { |question| question_url(question) }
  end

  # 질문 상세 페이지용 QAPage (답변이 하나도 없으면 Google 가이드상 QAPage 대상이 아니므로 출력하지 않음)
  def qa_page_jsonld(question)
    return nil if question.secret?

    entity = build_question_entity(question)
    return nil if entity[:answerCount].to_i.zero?

    {
      "@context": "https://schema.org",
      "@type": "QAPage",
      "mainEntity": entity
    }
  end

  # gretel 의 breadcrumb 으로 BreadcrumbList 생성
  def json_ld_for_breadcrumbs(links)
    return nil if links.blank? || links.size < 2

    {
      "@context": "https://schema.org",
      "@type": "BreadcrumbList",
      "itemListElement": links.each_with_index.map do |link, idx|
        {
          "@type": "ListItem",
          "position": idx + 1,
          "name": plain_text(link.text),
          "item": absolute_seo_url(link.url)
        }
      end
    }
  end

  private

  def site_url
    t(:site_full_url)
  end

  # 사이트 주인. 어느 페이지에서나 같은 인물로 인식되도록 @id, 이름, url 을 통일
  def json_ld_owner
    { "@type": "Person", "@id": "#{site_url}/#person", "name": SITE_OWNER_NAME, "url": "#{site_url}/" }
  end

  # 글 작성자. 작성자를 알 수 없으면 사이트 주인으로 본다
  def json_ld_author(user, fallback: nil)
    return json_ld_owner if user.nil? && fallback.blank?

    json_ld_member(user, fallback: fallback)
  end

  def plain(content)
    if content.respond_to?(:to_plain_text)
      content.to_plain_text.squish
    else
      plain_text(content).squish
    end
  end

  # 회원 페이지가 없는 사이트라 url 은 회원이 등록한 홈페이지만 쓴다. 관리자는 사이트 주인
  def json_ld_member(user, fallback: nil)
    return json_ld_owner if user&.admin?

    url = user.url if user&.url.to_s.match?(%r{\Ahttps?://}i)
    { "@type": "Person", "name": user&.nickname.presence || fallback.presence || t('ui.anonymous'), "url": url }.compact
  end

  def answer_entity(text, user, created_at, url)
    {
      "@type": "Answer",
      "text": text,
      "upvoteCount": 0, # 추천 기능이 없다
      "author": json_ld_member(user),
      "datePublished": created_at&.iso8601,
      "url": url
    }.compact
  end

  def build_question_entity(question)
    url = question_url(question)

    answers = question.answers.where(enable: true).to_a.map do |answer|
      [answer.accepted?, answer_entity(plain(answer.content), answer.user, answer.created_at, url)]
    end

    # 이 사이트는 댓글로 답변하므로 댓글도 답변으로 포함. 댓글에 달린 답글은 답변이 아니므로 제외
    question.comment_threads.where(parent_id: nil).includes(:user).order(:created_at).each do |comment|
      answers << [false, answer_entity(plain(comment.body), comment.user, comment.created_at, "#{url}#comment#{comment.id}")]
    end

    answers.reject! { |_, a| a[:text].blank? }

    accepted = answers.find { |is_accepted, _| is_accepted }&.last
    suggested = answers.reject { |is_accepted, _| is_accepted }.map(&:last)

    entity = {
      "@type": "Question",
      "name": question.title.to_s.squish,
      "text": plain(question.content).presence || question.title.to_s.squish,
      "answerCount": answers.size,
      "upvoteCount": 0,
      "datePublished": question.created_at.iso8601,
      "author": json_ld_member(question.user, fallback: question.try(:name))
    }

    entity[:acceptedAnswer] = accepted if accepted
    entity[:suggestedAnswer] = suggested if suggested.any?
    entity
  end
end
