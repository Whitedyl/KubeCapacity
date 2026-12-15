require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  test "registers a user, normalizes email, and signs them in" do
    assert_difference("User.count", 1) do
      post users_url,
           params: {
             user: {
               email_address: "  Person@Example.com ",
               password: "Password123!",
               password_confirmation: "Password123!"
             }
           }
    end

    assert_redirected_to root_url
    follow_redirect!
    assert_select ".flash-message", "Account created."
    assert_select ".site-header-actions", /person@example.com/
  end

  test "rejects a weak or mismatched password" do
    assert_no_difference("User.count") do
      post users_url,
           params: {
             user: {
               email_address: "person@example.com",
               password: "short",
               password_confirmation: "different"
             }
           }
    end

    assert_response :unprocessable_entity
    assert_select ".form-errors"
  end

  test "shows password and email constraints on the registration form" do
    get new_user_url

    assert_response :success
    assert_select "input[name='user[email_address]'][maxlength='254']"
    assert_select "input[name='user[password]'][minlength='8'][maxlength='72']"
    assert_select "input[name='user[password_confirmation]'][required]"
  end

  test "rejects passwords exceeding the bcrypt byte limit" do
    post users_url,
         params: {
           user: {
             email_address: "person@example.com",
             password: "é" * 37,
             password_confirmation: "é" * 37
           }
         }

    assert_response :unprocessable_entity
    assert_select ".form-errors", /72 bytes/
  end

  test "signs in with valid credentials" do
    user = create_user(email_address: "person@example.com")

    post session_url, params: { email_address: user.email_address, password: "Password123!" }

    assert_redirected_to root_url
    follow_redirect!
    assert_select ".site-header-actions", /person@example.com/
  end

  test "redirects unauthenticated visitors to sign in" do
    get root_url

    assert_redirected_to new_session_url
  end

  test "does not allow a user to view another user's scenario" do
    owner = create_user(email_address: "owner@example.com")
    owner.sizing_scenarios.create!(
      name: "Private workload",
      replica_count: 3,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )
    sign_in_as(create_user(email_address: "another@example.com"))

    get sizing_scenario_url(owner.sizing_scenarios.first)

    assert_response :not_found
  end
end
