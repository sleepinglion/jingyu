class UserAbility
  include CanCan::Ability

  # 작성자(user_id)가 있는 글
  OWNED_MODELS = [Blog, Notice, Question, GuestBook].freeze

  def initialize(user)
    user ||= User.new # guest user (not logged in)

    if user.admin? # 관리자는 전부 가능
      can :manage, :all
      return
    end

    can :read, [Blog, Gallery, Notice, GuestBook]
    can :read, Question, secret: false
    return unless user.persisted?

    # 회원은 질문·방명록을 쓸 수 있고, 수정·삭제는 본인 글만 (비밀글은 본인만 열람)
    can :create, [Question, GuestBook]
    can :read, Question, user_id: user.id
    can [:update, :destroy, :delete], OWNED_MODELS, user_id: user.id
  end
end
