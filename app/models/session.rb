# 로그인 한 번이 한 줄. 줄을 지우면 그 기기는 로그아웃된다
class Session < ApplicationRecord
  LIFETIME = 1.month

  belongs_to :user

  scope :active, -> { where(created_at: LIFETIME.ago..) }
  scope :expired, -> { where(created_at: ...LIFETIME.ago) }
end
