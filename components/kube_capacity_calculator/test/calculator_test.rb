require "minitest/autorun"
require "kube_capacity_calculator"

class CalculatorTest < Minitest::Test
  def test_calculates_usable_capacity_and_recommended_nodes
    result = calculator.call

    assert_equal 3000, result[:total_cpu_millicores]
    assert_equal 6144, result[:total_memory_megabytes]
    assert_equal 3200.0, result[:usable_node_cpu_millicores]
    assert_equal 6553.6, result[:usable_node_memory_megabytes]
    assert_equal 1, result[:recommended_nodes]
    assert_equal 93.75, result[:cpu_utilisation_percentage]
    assert_equal 93.75, result[:memory_utilisation_percentage]
  end

  def test_rounds_up_for_whole_replicas
    result = calculator(
      replica_count: 10,
      cpu_request_millicores: 1000,
      system_reserved_percentage: 0
    ).call

    assert_equal 3, result[:cpu_nodes_required]
  end

  def test_uses_the_larger_cpu_or_memory_node_requirement
    result = calculator(memory_request_megabytes: 2500).call

    assert_equal 1, result[:cpu_nodes_required]
    assert_equal 3, result[:memory_nodes_required]
    assert_equal 3, result[:recommended_nodes]
  end

  def test_rejects_non_positive_inputs
    error = assert_raises(ArgumentError) do
      calculator(replica_count: 0)
    end

    assert_match "positive integers", error.message
  end

  def test_rejects_invalid_system_reservation
    error = assert_raises(ArgumentError) do
      calculator(system_reserved_percentage: 100)
    end

    assert_match "between 0 and 99", error.message
  end

  def test_calculates_usable_node_capacity
    assert_equal 3200.0, KubeCapacityCalculator::Calculator.usable_capacity(4000, 20)
  end

  def test_rejects_a_replica_that_does_not_fit_after_reservation
    error = assert_raises(ArgumentError) do
      calculator(cpu_request_millicores: 3201)
    end

    assert_match "usable node capacity", error.message
  end

  private

  def calculator(**overrides)
    inputs = {
      replica_count: 6,
      cpu_request_millicores: 500,
      memory_request_megabytes: 1024,
      node_cpu_millicores: 4000,
      node_memory_megabytes: 8192,
      system_reserved_percentage: 20
    }.merge(overrides)

    KubeCapacityCalculator::Calculator.new(**inputs)
  end
end
