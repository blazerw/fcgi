module Auth::PasswordResets::FindUser
  private def user : User
    Repo.get(User, id).not_nil!
  end
end
