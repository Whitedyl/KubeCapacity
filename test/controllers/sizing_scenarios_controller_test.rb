require "test_helper"

class SizingScenariosControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user
    sign_in_as(@user)
  end

  test "shows the new scenario form" do
    get new_sizing_scenario_url

    assert_response :success
    assert_select "h1", "New sizing scenario"
    assert_select "form[action=?]", sizing_scenarios_path
    assert_select "legend", "Node capacity (per node)"
    assert_select "legend", "Workload"
    assert_select "input[name='sizing_scenario[system_reserved_percentage]'][value='20']"
    assert_select "input[type=number][max='2147483647']"
    assert_select "[data-controller='reservation-preview']"
    assert_select "[data-reservation-preview-target='cpuCapacity'][data-action='input->reservation-preview#update']"
    assert_select "[data-reservation-preview-target='memoryReserved']"
  end

  test "shows the edit form with the saved scenario values" do
    scenario = create_scenario

    get edit_sizing_scenario_url(scenario)

    assert_response :success
    assert_select "h1", "Edit sizing scenario"
    assert_select "input[name='sizing_scenario[name]'][value='Web workload']"
    assert_select ".form-section", /This is an editable estimate/
    assert_select ".form-section", { text: /New scenarios start with 20%/, count: 0 }
  end

  test "creates a scenario from the web form" do
    assert_difference("SizingScenario.count", 1) do
      post sizing_scenarios_url,
           params: {
             sizing_scenario: {
               name: "Web form workload",
               replica_count: 3,
               cpu_request_millicores: 500,
               memory_request_megabytes: 512,
               node_cpu_millicores: 4000,
               node_memory_megabytes: 8192,
               system_reserved_percentage: 20
             }
           }
    end

    assert_redirected_to sizing_scenario_url(SizingScenario.last)
    follow_redirect!
    assert_select ".flash-message", "Sizing scenario created."
  end

  test "shows validation errors for an invalid web form submission" do
    assert_no_difference("SizingScenario.count") do
      post sizing_scenarios_url,
           params: { sizing_scenario: { name: "", replica_count: 0 } }
    end

    assert_response :unprocessable_entity
    assert_select ".form-errors"
  end

  test "uses clear resource names in capacity validation errors" do
    post sizing_scenarios_url,
         params: {
           sizing_scenario: {
             name: "Oversized CPU workload",
             replica_count: 2,
             cpu_request_millicores: 3500,
             memory_request_megabytes: 512,
             node_cpu_millicores: 4000,
             node_memory_megabytes: 8192,
             system_reserved_percentage: 20
           }
         }

    assert_response :unprocessable_entity
    assert_select ".form-errors", /CPU request per replica \(millicores\) must fit/
  end

  test "updates a scenario from the web form" do
    scenario = create_scenario

    patch sizing_scenario_url(scenario),
          params: { sizing_scenario: { name: "Updated workload" } }

    assert_redirected_to sizing_scenario_url(scenario)
    assert_equal "Updated workload", scenario.reload.name
  end

  test "deletes a scenario from the web app and shows confirmation feedback" do
    scenario = create_scenario

    assert_difference("SizingScenario.count", -1) do
      delete sizing_scenario_url(scenario)
    end

    assert_redirected_to sizing_scenarios_url
    follow_redirect!
    assert_select ".flash-message", "Sizing scenario deleted."
  end

  test "shows validation errors for an invalid scenario update" do
    scenario = create_scenario

    patch sizing_scenario_url(scenario),
          params: { sizing_scenario: { replica_count: 0 } }

    assert_response :unprocessable_entity
    assert_select ".form-errors"
    assert_equal 3, scenario.reload.replica_count
  end

  test "shows an empty state when no scenarios exist" do
    get root_url

    assert_response :success
    assert_select "h1", "Capacity scenarios"
    assert_select "h2", "No scenarios yet"
  end

  test "lists saved scenarios and their recommended nodes" do
    scenario = create_scenario

    get root_url

    assert_response :success
    assert_select "td", scenario.name
    assert_select "td", "1"
  end

  test "shows old invalid scenarios in the list without calculating them" do
    scenario = create_legacy_invalid_scenario

    get root_url

    assert_response :success
    assert_select "td", scenario.name
    assert_select "td", "Needs correction"
  end

  test "shows a scenario and its capacity calculation" do
    scenario = create_scenario

    get sizing_scenario_url(scenario)

    assert_response :success
    assert_select "h1", scenario.name
    assert_select "strong", "1"
    assert_select "h2", "Node capacity after system reservation"
    assert_select "[data-turbo-confirm]"
  end

  test "shows correction guidance for an old invalid scenario" do
    scenario = create_legacy_invalid_scenario

    get sizing_scenario_url(scenario)

    assert_response :success
    assert_select ".form-errors", /no longer passes the capacity checks/
    assert_select "a[href=?]", edit_sizing_scenario_path(scenario), "Edit scenario"
  end

  private

  def create_scenario
    @user.sizing_scenarios.create!(
      name: "Web workload",
      replica_count: 3,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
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
