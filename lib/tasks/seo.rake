namespace :seo do
  desc "기존 업로드 사진에 SNS 공유용(og:image 1200x630) 버전 생성"
  task og_images: :environment do
    Gallery.find_each do |gallery|
      next if gallery.photo.blank?
      gallery.photo.recreate_versions!(:og)
      puts "gallery ##{gallery.id} ok"
    rescue StandardError => e
      puts "gallery ##{gallery.id} 실패: #{e.message}"
    end

    BlogPicture.find_each do |blog_picture|
      next if blog_picture.picture.blank?
      blog_picture.picture.recreate_versions!(:og)
      puts "blog_picture ##{blog_picture.id} ok"
    rescue StandardError => e
      puts "blog_picture ##{blog_picture.id} 실패: #{e.message}"
    end

    Rails.cache.delete_matched("og_image_exists/*") rescue nil
  end
end
