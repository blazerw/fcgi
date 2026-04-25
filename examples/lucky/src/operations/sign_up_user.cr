require "crypto/bcrypt/password"

class SignUpUser < Avram::Operation
  param_key :user

  attribute email : String
  attribute password : String
  attribute password_confirmation : String

  @user : User?

  def saved?
    valid? && !@user.nil?
  end

  def run : User?
    # Validations
    validate_required email, password, password_confirmation

    if password.value != password_confirmation.value
      password_confirmation.add_error "does not match"
    end

    if password.value && (password.value.to_s.size < 6 || password.value.to_s.size > 72)
      password.add_error "must be between 6 and 72 characters"
    end

    return nil unless valid?

    # Check uniqueness of email using Repo
    existing_user = Repo.get_by(User, email: email.value.to_s)
    if existing_user
      email.add_error "is already taken"
      return nil
    end

    user = User.new
    user.email = email.value.to_s
    user.encrypted_password = Crypto::Bcrypt::Password.create(password.value.to_s).to_s

    changeset = Repo.insert(user)
    if changeset.valid?
      @user = user
    else
      changeset.errors.each do |error|
        # Map Crecto errors to Avram attributes
        if error[:field] == "email"
          email.add_error(error[:message])
        elsif error[:field] == "password"
          password.add_error(error[:message])
        end
      end
      nil
    end
  end

  def self.create!(params : Lucky::Params) : User
    operation = new(params)
    user = operation.run
    if user
      user
    else
      raise "Could not create user: #{operation.errors}"
    end
  end

  def self.create(params : Lucky::Params, &)
    operation = new(params)
    user = operation.run
    yield operation, user
  end
end
