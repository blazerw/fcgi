class User < Crecto::Model
  include BaseModel
  include Carbon::Emailable

  schema "users" do
    field :email, String
    field :encrypted_password, String
  end

  def emailable : Carbon::Address
    Carbon::Address.new(email.to_s)
  end
end
