require "crypto/bcrypt/password"

class ResetPassword < Avram::Operation
  param_key :user

  attribute password : String
  attribute password_confirmation : String

  property user : User?

  def saved?
    valid? && !@user.nil?
  end

  def run : User?
    user = @user.not_nil!

    # Validations
    validate_required password, password_confirmation

    if password.value != password_confirmation.value
      password_confirmation.add_error "does not match"
    end

    if password.value && (password.value.to_s.size < 6 || password.value.to_s.size > 72)
      password.add_error "must be between 6 and 72 characters"
    end

    return nil unless valid?

    user.encrypted_password = Crypto::Bcrypt::Password.create(password.value.to_s).to_s

    changeset = Repo.update(user)
    if changeset.valid?
      @user = user
    else
      changeset.errors.each do |error|
        if error[:field] == "password"
          password.add_error(error[:message])
        end
      end
      nil
    end
  end

  def self.update(user : User, params : Lucky::Params, &)
    operation = new(params)
    operation.user = user
    result_user = operation.run
    yield operation, result_user
  end
end
