require "crypto/bcrypt/password"

class UserFactory
  def self.create(email : String? = nil, password : String = "password") : User
    email ||= "test-#{Random.new.next_int}@example.com"
    encrypted_password = Crypto::Bcrypt::Password.create(password).to_s
    user = User.new
    user.email = email
    user.encrypted_password = encrypted_password
    Repo.insert(user).instance
  end
end
