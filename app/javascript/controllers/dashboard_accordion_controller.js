import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["state", "school"]
  static values = {
    scope: { type: String, default: "shared" }
  }

  connect() {
    this.restore()
  }

  stateTargetConnected(element) {
    element.addEventListener("toggle", this.handleStateToggle)
  }

  stateTargetDisconnected(element) {
    element.removeEventListener("toggle", this.handleStateToggle)
  }

  schoolTargetConnected(element) {
    element.addEventListener("toggle", this.handleSchoolToggle)
  }

  schoolTargetDisconnected(element) {
    element.removeEventListener("toggle", this.handleSchoolToggle)
  }

  handleStateToggle = (event) => {
    const details = event.currentTarget
    const stateKey = details.dataset.stateKey
    const data = this.readState()

    if (details.open) {
      data.stateKey = stateKey
    } else if (data.stateKey === stateKey) {
      data.stateKey = null
      data.schoolId = null
    }

    this.writeState(data)
  }

  handleSchoolToggle = (event) => {
    const details = event.currentTarget
    const stateKey = details.dataset.stateKey
    const schoolId = details.dataset.schoolId
    const data = this.readState()

    if (details.open) {
      data.stateKey = stateKey
      data.schoolId = schoolId
    } else if (data.schoolId === schoolId) {
      data.schoolId = null
    }

    this.writeState(data)
  }

  restore() {
    const { stateKey, schoolId } = this.readState()
    if (!stateKey) return

    const matchingState = this.stateTargets.find(
      (el) => el.dataset.stateKey === stateKey
    )
    if (!matchingState) return

    matchingState.open = true

    if (!schoolId) return

    const matchingSchool = this.schoolTargets.find(
      (el) => el.dataset.stateKey === stateKey && el.dataset.schoolId === schoolId
    )
    if (matchingSchool) {
      matchingSchool.open = true
    }
  }

  get storageKey() {
    return `dashboard-accordion:${this.scopeValue}`
  }

  readState() {
    try {
      return JSON.parse(sessionStorage.getItem(this.storageKey)) || {}
    } catch {
      return {}
    }
  }

  writeState(payload) {
    try {
      sessionStorage.setItem(this.storageKey, JSON.stringify(payload))
    } catch {
      // Ignore storage quota / privacy mode errors
    }
  }
}
