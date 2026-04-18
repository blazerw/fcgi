module Auth::PasswordResets::RequireToken
  macro included
    before require_valid_password_reset_token
  end

  abstract def token : String
  abstract def user : User

  private def require_valid_password_reset_token
    expected_token = Digest::SHA256.hexdigest(user.id.to_s + user.encrypted_password.to_s + Lucky::Server.settings.secret_key_base)
    if expected_token == token
      continue
    else
      flash.failure = "The password reset link is incorrect or expired. Please try again."
      redirect to: PasswordResetRequests::New
    end
  end
end
