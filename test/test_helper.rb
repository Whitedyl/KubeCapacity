ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module UserTestHelper
  def create_user(email_address: "user#{User.count + 1}@example.com", password: "Password123!")
    User.create!(
      email_address: email_address,
      password: password,
      password_confirmation: password
    )
  end
end

class ActiveSupport::TestCase
  include UserTestHelper
end

class ActionDispatch::IntegrationTest
  include UserTestHelper

  def sign_in_as(user, password: "Password123!")
    post session_url, params: { email_address: user.email_address, password: password }
  end
end
