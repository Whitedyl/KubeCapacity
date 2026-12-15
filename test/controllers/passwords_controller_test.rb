require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "queues reset instructions for a registered email" do
    user = create_user(email_address: "reset@example.com")

    assert_enqueued_emails 1 do
      post passwords_url, params: { email_address: user.email_address }
    end

    assert_redirected_to new_session_url
    assert_equal "Password reset instructions sent (if user with that email address exists).", flash[:notice]
  end

  test "updates a password with a valid reset token and expires existing sessions" do
    user = create_user(email_address: "reset@example.com")
    user.sessions.create!
    reset_token = user.password_reset_token

    put password_url(reset_token),
        params: {
          password: "UpdatedPassword123!",
          password_confirmation: "UpdatedPassword123!"
        }

    assert_redirected_to new_session_url
    assert user.reload.authenticate("UpdatedPassword123!")
    assert_not user.authenticate("Password123!")
    assert_empty user.sessions
  end

  test "rejects an invalid password reset token" do
    get edit_password_url("invalid-token")

    assert_redirected_to new_password_url
    assert_equal "Password reset link is invalid or has expired.", flash[:alert]
  end
end
