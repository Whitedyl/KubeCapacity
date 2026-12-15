# KubeCapacity Calculator

A small Ruby library for estimating how many Kubernetes nodes are needed for a
workload of identical replicas. Each replica must fit on one node after system
reservation.

```ruby
require "kube_capacity_calculator"

result = KubeCapacityCalculator::Calculator.new(
  replica_count: 6,
  cpu_request_millicores: 500,
  memory_request_megabytes: 1024,
  node_cpu_millicores: 4000,
  node_memory_megabytes: 8192,
  system_reserved_percentage: 20
).call

result[:recommended_nodes]
```

Inputs must be positive integers, and the system reservation must be between
0 and 99 percent. A replica that exceeds a node's usable CPU or memory raises
`ArgumentError`.

Run the library's tests from the project root:

```powershell
bundle exec ruby components\kube_capacity_calculator\test\calculator_test.rb
```
