class PasswordResets::Edit < BrowserAction
  include Auth::PasswordResets::Base
  include Auth::PasswordResets::TokenFromSession

  get "/password_resets/:id/edit" do
    html NewPage, operation: ResetPassword.new, user_id: id.to_i64
  end
end
