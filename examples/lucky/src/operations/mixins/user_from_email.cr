module UserFromEmail
  private def user_from_email : User?
    email.value.try do |value|
      Repo.get_by(User, email: value.to_s)
    end
  end
end
