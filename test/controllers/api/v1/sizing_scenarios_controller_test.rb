require "test_helper"

class Api::V1::SizingScenariosControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user
    sign_in_as(@user)
  end

  test "lists saved sizing scenarios" do
    scenario = create_scenario(name: "Saved workload")

    get api_v1_sizing_scenarios_url, as: :json

    assert_response :success
    response_body = JSON.parse(response.body)
    assert_equal 1, response_body.length
    assert_equal scenario.id, response_body.first["id"]
  end

  test "lists old invalid scenarios with validation errors instead of calculating them" do
    scenario = create_legacy_invalid_scenario

    get api_v1_sizing_scenarios_url, as: :json

    assert_response :success
    response_body = JSON.parse(response.body)
    invalid_response = response_body.find { |item| item["id"] == scenario.id }
    assert invalid_response["errors"].any?
    assert_nil invalid_response["calculation"]
  end

  test "creates a sizing scenario and returns its calculation" do
    assert_difference("SizingScenario.count", 1) do
      post api_v1_sizing_scenarios_url,
           params: {
             sizing_scenario: {
               name: "Web application",
               replica_count: 6,
               cpu_request_millicores: 500,
               memory_request_megabytes: 1024,
               node_cpu_millicores: 4000,
               node_memory_megabytes: 8192,
               system_reserved_percentage: 20
             }
           },
           as: :json
    end

    assert_response :created
    response_body = JSON.parse(response.body)
    assert_equal "Web application", response_body["name"]
    assert_equal 1, response_body.dig("calculation", "recommended_nodes")
    assert_equal 3200.0, response_body.dig("calculation", "usable_node_cpu_millicores")
    assert_equal 6553.6, response_body.dig("calculation", "usable_node_memory_megabytes")
  end

  test "assigns a created scenario to the signed-in user" do
    other_user = create_user

    post api_v1_sizing_scenarios_url,
         params: {
           sizing_scenario: {
             name: "Owned workload",
             replica_count: 3,
             cpu_request_millicores: 500,
             memory_request_megabytes: 512,
             node_cpu_millicores: 4000,
             node_memory_megabytes: 8192,
             system_reserved_percentage: 20,
             user_id: other_user.id
           }
         },
         as: :json

    assert_response :created
    scenario = SizingScenario.find(JSON.parse(response.body)["id"])
    assert_equal @user, scenario.user
  end

  test "updates a saved sizing scenario" do
    scenario = create_scenario(name: "Old name")

    patch api_v1_sizing_scenario_url(scenario),
          params: { sizing_scenario: { name: "Updated name" } },
          as: :json

    assert_response :success
    assert_equal "Updated name", JSON.parse(response.body)["name"]
    assert_equal "Updated name", scenario.reload.name
  end

  test "rejects an invalid sizing scenario update" do
    scenario = create_scenario

    patch api_v1_sizing_scenario_url(scenario),
          params: { sizing_scenario: { replica_count: 0 } },
          as: :json

    assert_response :unprocessable_entity
    assert JSON.parse(response.body)["errors"].any?
    assert_equal 3, scenario.reload.replica_count
  end

  test "deletes a sizing scenario" do
    scenario = create_scenario

    assert_difference("SizingScenario.count", -1) do
      delete api_v1_sizing_scenario_url(scenario), as: :json
    end

    assert_response :no_content
  end

  test "rejects an invalid sizing scenario" do
    assert_no_difference("SizingScenario.count") do
      post api_v1_sizing_scenarios_url,
           params: {
             sizing_scenario: {
               name: "",
               replica_count: 0
             }
           },
           as: :json
    end

    assert_response :unprocessable_entity
    assert JSON.parse(response.body)["errors"].any?
  end

  test "returns a saved sizing scenario and its calculation" do
    scenario = @user.sizing_scenarios.create!(
      name: "Saved workload",
      replica_count: 3,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )

    get api_v1_sizing_scenario_url(scenario), as: :json

    assert_response :success
    response_body = JSON.parse(response.body)
    assert_equal scenario.id, response_body["id"]
    assert_equal 1, response_body.dig("calculation", "recommended_nodes")
  end

  test "returns validation errors for an old invalid scenario" do
    scenario = create_legacy_invalid_scenario

    get api_v1_sizing_scenario_url(scenario), as: :json

    assert_response :success
    response_body = JSON.parse(response.body)
    assert response_body["errors"].any?
    assert_nil response_body["calculation"]
  end

  test "requires a signed-in session for API requests" do
    delete session_url

    get api_v1_sizing_scenarios_url, as: :json

    assert_response :unauthorized
    assert_equal [ "Authentication required." ], JSON.parse(response.body)["errors"]
  end

  test "does not expose another user's scenario" do
    other_user = create_user
    scenario = other_user.sizing_scenarios.create!(
      name: "Private workload",
      replica_count: 3,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )

    get api_v1_sizing_scenario_url(scenario), as: :json

    assert_response :not_found
    assert_equal [ "Sizing scenario not found." ], JSON.parse(response.body)["errors"]
  end

  test "does not allow changing or deleting another user's scenario" do
    other_user = create_user
    scenario = other_user.sizing_scenarios.create!(
      name: "Private workload",
      replica_count: 3,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )

    patch api_v1_sizing_scenario_url(scenario),
          params: { sizing_scenario: { name: "Changed by another user" } },
          as: :json

    assert_response :not_found
    assert_equal "Private workload", scenario.reload.name

    delete api_v1_sizing_scenario_url(scenario), as: :json

    assert_response :not_found
    assert SizingScenario.exists?(scenario.id)
  end

  test "lists only the signed-in user's scenarios" do
    own_scenario = create_scenario(name: "My workload")
    other_user = create_user
    other_user.sizing_scenarios.create!(
      name: "Other workload",
      replica_count: 3,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )

    get api_v1_sizing_scenarios_url, as: :json

    assert_response :success
    response_body = JSON.parse(response.body)
    assert_equal [ own_scenario.id ], response_body.map { |item| item["id"] }
  end

  private

  def create_scenario(attributes = {})
    @user.sizing_scenarios.create!(
      {
        name: "Web workload",
        replica_count: 3,
        cpu_request_millicores: 500,
        memory_request_megabytes: 512,
        node_cpu_millicores: 4000,
        node_memory_megabytes: 8192,
        system_reserved_percentage: 20
      }.merge(attributes)
    )
  end

  def create_legacy_invalid_scenario
    scenario = @user.sizing_scenarios.new(
      name: "Old oversized workload",
      replica_count: 2,
      cpu_request_millicores: 3500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )
    scenario.save!(validate: false)
    scenario
  end
end
