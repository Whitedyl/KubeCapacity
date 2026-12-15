require "test_helper"

class SizingScenarioTest < ActiveSupport::TestCase
  test "accepts a complete sizing scenario" do
    scenario = SizingScenario.new(
      user: create_user,
      name: "Web workload",
      replica_count: 3,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )

    assert_predicate scenario, :valid?
  end

  test "rejects missing and non-positive capacity values" do
    scenario = SizingScenario.new(user: create_user)

    assert_not_predicate scenario, :valid?
    assert_includes scenario.errors[:name], "can't be blank"

    scenario.assign_attributes(
      name: "Invalid workload",
      replica_count: 0,
      cpu_request_millicores: -1,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 100
    )

    assert_not_predicate scenario, :valid?
    assert scenario.errors[:replica_count].any?
    assert scenario.errors[:cpu_request_millicores].any?
    assert scenario.errors[:system_reserved_percentage].any?
  end

  test "rejects values above the database-safe integer limit" do
    scenario = SizingScenario.new(
      user: create_user,
      name: "Too many replicas",
      replica_count: SizingScenario::MAX_INTEGER + 1,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )

    assert_not_predicate scenario, :valid?
    assert scenario.errors[:replica_count].any?
  end

  test "rejects scenario names longer than 100 characters" do
    scenario = SizingScenario.new(
      user: create_user,
      name: "a" * 101,
      replica_count: 3,
      cpu_request_millicores: 500,
      memory_request_megabytes: 512,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )

    assert_not_predicate scenario, :valid?
    assert scenario.errors[:name].any?
  end

  test "rejects a replica request larger than one node's usable capacity" do
    scenario = SizingScenario.new(
      user: create_user,
      name: "Oversized replica",
      replica_count: 2,
      cpu_request_millicores: 3201,
      memory_request_megabytes: 7000,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    )

    assert_not_predicate scenario, :valid?
    assert scenario.errors[:cpu_request_millicores].any?
    assert scenario.errors[:memory_request_megabytes].any?
  end

  test "allows total workload demand to exceed one node's capacity" do
    scenario = SizingScenario.new(
      user: create_user,
      name: "Multi-node workload",
      replica_count: 5,
      cpu_request_millicores: 1000,
      memory_request_megabytes: 1024,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 0
    )

    assert_predicate scenario, :valid?
  end
end
