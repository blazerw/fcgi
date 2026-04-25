class SignIns::Create < BrowserAction
  include Auth::RedirectSignedInUsers

  post "/sign_in" do
    SignInUser.run(params) do |operation, authenticated_user|
      if authenticated_user
        sign_in(authenticated_user)
        flash.success = "You're now signed in"
        path = session.get?(:requested_path) || Home::Index.path
        session.delete(:requested_path)
        redirect to: path
      else
        flash.failure = "Sign in failed"
        html NewPage, operation: operation
      end
    end
  end
end
