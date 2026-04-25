database_name = "lucky_#{LuckyEnv.environment}"

# Avram is only used for Lucky internal components (like operations)
# when not using it as the primary ORM.
class UnusedDB < Avram::Database
end

UnusedDB.configure do |settings|
  settings.credentials = Avram::Credentials.void
end

Avram.configure do |settings|
  settings.database_to_migrate = UnusedDB
end

# Crecto Configuration
module Repo
  extend Crecto::Repo

  config do |conf|
    conf.adapter = Crecto::Adapters::Mysql
    conf.uri = ENV["DATABASE_URL"]? || "mysql://user:pass@localhost:3306/#{database_name}"
  end
end
