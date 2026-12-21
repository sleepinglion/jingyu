class User < ApplicationRecord
  # 외부로 나가는 JSON 에 넣지 않을 항목
  PRIVATE_ATTRIBUTES = %w[password_digest sign_in_count current_sign_in_at last_sign_in_at current_sign_in_ip last_sign_in_ip].freeze

  has_secure_password reset_token: { expires_in: 6.hours }
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :nickname, presence: true
  validates :email, presence: true
  validates :email, format: { with: /\A[^@\s]+@[^@\s]+\z/ }, uniqueness: true, allow_blank: true
  validates :password, length: { minimum: 4 }, allow_blank: true

  has_many :sessions, dependent: :destroy
  has_many :notice, :dependent=> :destroy
  has_many :blog, :dependent=> :destroy

  has_many :user_authentications, dependent: :destroy
  has_many :user_pictures, dependent: :destroy

  accepts_nested_attributes_for :user_authentications, allow_destroy: true
  # 파일을 고르지 않은 빈 사진 폼은 무시 (picture 컬럼 NOT NULL)
  accepts_nested_attributes_for :user_pictures, allow_destroy: true,
                                reject_if: ->(attrs) { attrs['id'].blank? && attrs['picture'].blank? }

  # 비밀번호를 바꾸면 다른 기기는 로그아웃
  after_update :destroy_other_sessions, if: :saved_change_to_password_digest?

  def self.create_from_omniauth(auth)
    create(
      email: auth.info.email.presence || "dummy#{SecureRandom.hex(10)}@dummy.com",
      nickname: auth.info.name,
      password: SecureRandom.base58(24)
    )
  end

  # 회원정보의 '로그인 n회' 등에 쓰는 기록
  def track_sign_in(ip)
    now = Time.current
    update_columns(sign_in_count: sign_in_count.to_i + 1,
                   last_sign_in_at: current_sign_in_at || now, current_sign_in_at: now,
                   last_sign_in_ip: current_sign_in_ip || ip, current_sign_in_ip: ip)
  end

  def serializable_hash(options = nil)
    options = (options || {}).dup
    options[:except] = Array(options[:except]).map(&:to_s) | PRIVATE_ATTRIBUTES
    super(options)
  end

  def admin?
    admin
  end

  private

  def destroy_other_sessions
    sessions.where.not(id: Current.session&.id).delete_all
  end
end
