require "kube_capacity_calculator"

# Estimates node capacity for identical replicas that cannot be split across nodes.
class SizingCalculator
  def initialize(scenario)
    @scenario = scenario
  end

  def call
    KubeCapacityCalculator::Calculator.new(
      replica_count: scenario.replica_count,
      cpu_request_millicores: scenario.cpu_request_millicores,
      memory_request_megabytes: scenario.memory_request_megabytes,
      node_cpu_millicores: scenario.node_cpu_millicores,
      node_memory_megabytes: scenario.node_memory_megabytes,
      system_reserved_percentage: scenario.system_reserved_percentage
    ).call
  end

  private

  attr_reader :scenario
end
