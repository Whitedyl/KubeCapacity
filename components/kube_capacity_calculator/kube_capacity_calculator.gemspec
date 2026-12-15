require_relative "lib/kube_capacity_calculator/version"

Gem::Specification.new do |spec|
  spec.name = "kube_capacity_calculator"
  spec.version = KubeCapacityCalculator::VERSION
  spec.summary = "Estimate Kubernetes node capacity for identical replicas"
  spec.authors = [ "KubeCapacity project" ]
  spec.files = Dir.chdir(__dir__) { Dir["lib/**/*.rb", "README.md"] }
  spec.require_paths = [ "lib" ]
end
