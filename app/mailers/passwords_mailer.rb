class PasswordsMailer < ApplicationMailer
  def reset(user)
    @user = user
    mail to: user.email, subject: t("auth.mailer.subject")
  end
end
