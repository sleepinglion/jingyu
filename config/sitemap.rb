# Set the host name for URL creation
SitemapGenerator::Sitemap.default_host = "https://www.jingyu.pe.kr"
SitemapGenerator::Sitemap.compress = true

SitemapGenerator::Sitemap.create do
  # root(/) 는 sitemap_generator 가 자동으로 추가함

  add intro_index_path, priority: 0.8, changefreq: 'monthly'

  add galleries_path, priority: 0.7, changefreq: 'weekly', lastmod: Gallery.where(enable: true).maximum(:updated_at)
  GalleryCategory.where(enable: true).order(:id).offset(1).each do |gallery_category| # 첫 카테고리는 /galleries 와 동일
    add galleries_path(gallery_category_id: gallery_category.id), priority: 0.6, changefreq: 'weekly'
  end
  Gallery.where(enable: true).find_each do |gallery|
    add gallery_path(gallery), priority: 0.5, lastmod: gallery.updated_at,
        images: (gallery.photo.present? ? [{ loc: (gallery.photo.url.to_s.start_with?('//') ? "https:#{gallery.photo.url}" : gallery.photo.url.to_s), title: gallery.title }] : [])
  end

  add blogs_path, priority: 0.9, changefreq: 'daily', lastmod: Blog.where(enable: true).maximum(:updated_at)
  BlogCategory.where(enable: true).find_each do |blog_category|
    add blogs_path(blog_category_id: blog_category.id), priority: 0.7, changefreq: 'weekly'
  end
  Blog.where(enable: true).find_each do |blog|
    add blog_path(blog), priority: 0.8, lastmod: blog.updated_at
  end

  add questions_path, changefreq: 'weekly'
  Question.where(enable: true, secret: false).find_each do |question|
    add question_path(question), lastmod: question.updated_at
  end

  add guest_books_path, changefreq: 'weekly'
  GuestBook.where(enable: true).find_each do |guest_book|
    add guest_book_path(guest_book), lastmod: guest_book.updated_at
  end

  add notices_path, changefreq: 'weekly'
  Notice.where(enable: true).find_each do |notice|
    add notice_path(notice), lastmod: notice.updated_at
  end

  add faqs_path, priority: 0.7, changefreq: 'monthly'
  Faq.where(enable: true).find_each do |faq|
    add faq_path(faq), lastmod: faq.updated_at
  end

  # 글이 5개 이상인 태그만 색인 대상 (그 미만은 noindex 처리됨)
  ActsAsTaggableOn::Tag.where('taggings_count >= ?', 5).find_each do |tag|
    blog_ids = ActsAsTaggableOn::Tagging.where(tag_id: tag.id, taggable_type: 'Blog').select(:taggable_id)
    blogs = Blog.where(enable: true, id: blog_ids)
    next if blogs.count < 5

    add tag_path(tag: tag.name), priority: 0.5, changefreq: 'weekly',
        lastmod: blogs.maximum(:updated_at)
  end
end
