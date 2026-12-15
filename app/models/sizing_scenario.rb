require "kube_capacity_calculator"

class SizingScenario < ApplicationRecord
  belongs_to :user

  MAX_INTEGER = 2_147_483_647

  validates :name, presence: true, length: { maximum: 100 }
  validates :replica_count,
            :cpu_request_millicores,
            :memory_request_megabytes,
            :node_cpu_millicores,
            :node_memory_megabytes,
            presence: true,
            numericality: {
              only_integer: true,
              greater_than: 0,
              less_than_or_equal_to: MAX_INTEGER
            }
  validates :system_reserved_percentage,
            presence: true,
            numericality: { only_integer: true, in: 0..99 }
  validate :resource_requests_fit_node

  private

  def resource_requests_fit_node
    return unless capacity_inputs_are_valid?

    usable_cpu = usable_capacity(node_cpu_millicores)
    usable_memory = usable_capacity(node_memory_megabytes)

    if cpu_request_millicores > usable_cpu
      errors.add(:cpu_request_millicores, "must fit within one node's usable CPU capacity (#{usable_cpu.round(2)}m)")
    end

    if memory_request_megabytes > usable_memory
      errors.add(:memory_request_megabytes, "must fit within one node's usable memory capacity (#{usable_memory.round(2)} MB)")
    end
  end

  def capacity_inputs_are_valid?
    values = [
      replica_count,
      cpu_request_millicores,
      memory_request_megabytes,
      node_cpu_millicores,
      node_memory_megabytes
    ]

    values.all? { |value| value.is_a?(Integer) && value.positive? } &&
      system_reserved_percentage.is_a?(Integer) &&
      system_reserved_percentage.between?(0, 99)
  end

  def usable_capacity(node_capacity)
    KubeCapacityCalculator::Calculator.usable_capacity(
      node_capacity,
      system_reserved_percentage
    )
  end
end
