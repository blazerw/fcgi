class PasswordResetRequestEmail < BaseEmail
  Habitat.create { setting stubbed_token : String? }
  delegate stubbed_token, to: :settings

  def initialize(@user : User)
    @token = stubbed_token || Digest::SHA256.hexdigest(@user.id.to_s + @user.encrypted_password.to_s + Lucky::Server.settings.secret_key_base)
  end

  to @user
  from "myapp@support.com" # or set a default in src/emails/base_email.cr
  subject "Reset your password"
  templates html, text
end
