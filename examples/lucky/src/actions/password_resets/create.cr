class PasswordResets::Create < BrowserAction
  include Auth::PasswordResets::Base
  include Auth::PasswordResets::TokenFromSession

  post "/password_resets/:id" do
    ResetPassword.update(user, params) do |operation, updated_user|
      if operation.saved? && updated_user
        session.delete(:password_reset_token)
        sign_in updated_user
        flash.success = "Your password has been reset"
        redirect to: Home::Index
      else
        html NewPage, operation: operation, user_id: id.to_i64
      end
    end
  end
end
