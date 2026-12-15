require_relative "kube_capacity_calculator/version"

module KubeCapacityCalculator
  class Calculator
    def self.usable_capacity(capacity, system_reserved_percentage)
      unless capacity.is_a?(Integer) && capacity.positive?
        raise ArgumentError, "node capacity must be a positive integer"
      end

      unless system_reserved_percentage.is_a?(Integer) && system_reserved_percentage.between?(0, 99)
        raise ArgumentError, "system reservation must be an integer between 0 and 99"
      end

      capacity * (100 - system_reserved_percentage) / 100.0
    end

    def initialize(
      replica_count:,
      cpu_request_millicores:,
      memory_request_megabytes:,
      node_cpu_millicores:,
      node_memory_megabytes:,
      system_reserved_percentage:
    )
      @replica_count = replica_count
      @cpu_request_millicores = cpu_request_millicores
      @memory_request_megabytes = memory_request_megabytes
      @node_cpu_millicores = node_cpu_millicores
      @node_memory_megabytes = node_memory_megabytes
      @system_reserved_percentage = system_reserved_percentage

      validate_inputs!
    end

    def call
      cpu_nodes = nodes_required(cpu_request_millicores, usable_node_cpu)
      memory_nodes = nodes_required(memory_request_megabytes, usable_node_memory)
      recommended_nodes = [ cpu_nodes, memory_nodes ].max
      total_cpu = replica_count * cpu_request_millicores
      total_memory = replica_count * memory_request_megabytes

      {
        total_cpu_millicores: total_cpu,
        total_memory_megabytes: total_memory,
        usable_node_cpu_millicores: usable_node_cpu.round(2),
        usable_node_memory_megabytes: usable_node_memory.round(2),
        cpu_nodes_required: cpu_nodes,
        memory_nodes_required: memory_nodes,
        recommended_nodes: recommended_nodes,
        cpu_utilisation_percentage: utilisation(total_cpu, usable_node_cpu, recommended_nodes),
        memory_utilisation_percentage: utilisation(total_memory, usable_node_memory, recommended_nodes)
      }
    end

    private

    attr_reader :replica_count,
                :cpu_request_millicores,
                :memory_request_megabytes,
                :node_cpu_millicores,
                :node_memory_megabytes,
                :system_reserved_percentage

    def validate_inputs!
      integer_inputs = [
        replica_count,
        cpu_request_millicores,
        memory_request_megabytes,
        node_cpu_millicores,
        node_memory_megabytes
      ]

      unless integer_inputs.all? { |value| value.is_a?(Integer) && value.positive? }
        raise ArgumentError, "replica count and resource values must be positive integers"
      end

      unless system_reserved_percentage.is_a?(Integer) && system_reserved_percentage.between?(0, 99)
        raise ArgumentError, "system reservation must be an integer between 0 and 99"
      end

      if cpu_request_millicores > usable_node_cpu
        raise ArgumentError, "CPU request per replica must fit within usable node capacity"
      end

      if memory_request_megabytes > usable_node_memory
        raise ArgumentError, "memory request per replica must fit within usable node capacity"
      end
    end

    def usable_node_cpu
      self.class.usable_capacity(node_cpu_millicores, system_reserved_percentage)
    end

    def usable_node_memory
      self.class.usable_capacity(node_memory_megabytes, system_reserved_percentage)
    end

    def nodes_required(request_per_replica, usable_capacity)
      replicas_per_node = (usable_capacity / request_per_replica).floor
      (replica_count + replicas_per_node - 1) / replicas_per_node
    end

    def utilisation(required, usable_capacity, node_count)
      (required / (usable_capacity * node_count) * 100).round(2)
    end
  end
end
