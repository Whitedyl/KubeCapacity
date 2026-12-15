import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["cpuCapacity", "memoryCapacity", "percentage", "cpuReserved", "memoryReserved"]

  connect() {
    this.update()
  }

  update() {
    this.cpuReservedTarget.textContent = this.reservedAmount(
      this.cpuCapacityTarget.value,
      this.percentageTarget.value,
      "m"
    )
    this.memoryReservedTarget.textContent = this.reservedAmount(
      this.memoryCapacityTarget.value,
      this.percentageTarget.value,
      "MB"
    )
  }

  reservedAmount(capacity, percentage, unit) {
    if (capacity === "" || percentage === "") {
      return "—"
    }

    const amount = Number(capacity) * Number(percentage) / 100
    if (!Number.isFinite(amount) || amount < 0) {
      return "—"
    }

    return `${new Intl.NumberFormat(undefined, { maximumFractionDigits: 2 }).format(amount)} ${unit}`
  }
}
