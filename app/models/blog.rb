class Blog < ApplicationRecord
  is_impressionable
  acts_as_taggable
  acts_as_commentable
  has_rich_text :content
  #ActsAsTaggableOn.delimiter = ','
  #ActsAsTaggableOn.force_lowercase = true
  validates_presence_of :title, :description
  validates_length_of :title, :minimum => 2, :maximum => 60
  belongs_to :user
  belongs_to :blog_category, :autosave => true, :counter_cache => true
  has_one :blog_picture, dependent: :destroy
  # 사진을 고르지 않고 저장하면 기존 사진 유지, 고르면 교체
  accepts_nested_attributes_for :blog_picture, allow_destroy: true, update_only: true,
                                reject_if: ->(attrs) { attrs['picture'].blank? && attrs['_destroy'].blank? }
end
