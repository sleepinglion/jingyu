xml.instruct! :xml, :version => "1.0"
xml.rss :version => "2.0", "xmlns:atom" => "http://www.w3.org/2005/Atom", "xmlns:dc" => "http://purl.org/dc/elements/1.1/" do
  xml.channel do
    xml.title @application_name
    xml.description @meta_description
    xml.link root_url
    xml.language I18n.locale.to_s
    xml.tag! "atom:link", href: "#{t(:site_full_url)}/feed.rss", rel: "self", type: "application/rss+xml"
    xml.lastBuildDate @blogs.first.updated_at.rfc2822 if @blogs.any?

    @blogs.each do |article|
      xml.item do
        xml.title article.title.to_s
        xml.tag! "dc:creator", (article.user&.nickname.presence || "정진규")
        xml.pubDate article.created_at.rfc2822
        xml.link blog_url(article)
        xml.guid blog_url(article), isPermaLink: "true"
        xml.category article.blog_category.title if article.blog_category

        text = article.content.to_plain_text
        html = ERB::Util.html_escape(text).gsub("\n", "<br />")

        if article.blog_picture&.picture.present?
          image_url = absolute_seo_url(article.blog_picture.picture.large_thumb.url)
          caption = ERB::Util.html_escape(article.title)
          html = "<p><img src=\"#{image_url}\" alt=\"#{caption}\" /></p>" + html
        end

        xml.description "<p>#{html}</p>"
      end
    end
  end
end
