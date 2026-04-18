require "crypto/bcrypt/password"

class SignInUser < Avram::Operation
  param_key :user

  attribute email : String
  attribute password : String

  def run : User?
    validate_required email, password

    user = Repo.get_by(User, email: email.value.to_s)
    validate_credentials(user)

    if valid?
      user
    else
      nil
    end
  end

  private def validate_credentials(user)
    if user
      unless Crypto::Bcrypt::Password.new(user.encrypted_password.to_s) == password.value.to_s
        password.add_error "is wrong"
      end
    else
      email.add_error "is not in our system"
    end
  end

  def self.run(params : Lucky::Params, &)
    operation = new(params)
    user = operation.run
    yield operation, user
  end
end
