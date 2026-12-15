
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    ownUrls: Array,
    opponentUrls: Array
  }

  connect() {
    this.cancelled = false
    this.scheduledCallback = null
    this.timeoutId = null

    this.loadHandler = () => this.schedulePreloading()

    if (document.readyState === "complete") {
      this.schedulePreloading()
    } else {
      window.addEventListener("load", this.loadHandler, { once: true })
    }
  }

  disconnect() {
    this.cancelled = true

    window.removeEventListener("load", this.loadHandler)

    if (
      this.scheduledCallback !== null &&
      "cancelIdleCallback" in window
    ) {
      window.cancelIdleCallback(this.scheduledCallback)
    }

    if (this.timeoutId !== null) {
      window.clearTimeout(this.timeoutId)
    }
  }

  schedulePreloading() {
    if (this.cancelled) return

    const start = () => {
      this.scheduledCallback = null
      this.preloadImages()
    }

    if ("requestIdleCallback" in window) {
      this.scheduledCallback = window.requestIdleCallback(start, {
        timeout: 2500
      })
    } else {
      this.timeoutId = window.setTimeout(start, 1000)
    }
  }

  async preloadImages() {
    const urls = [
      ...new Set([
        ...this.ownUrlsValue,
        ...this.opponentUrlsValue
      ])
    ]

    let nextIndex = 0

    const worker = async () => {
      while (!this.cancelled && nextIndex < urls.length) {
        const url = urls[nextIndex++]
        await this.loadImage(url)
      }
    }

    await Promise.all([
      worker(),
      worker(),
      worker()
    ])
  }

  loadImage(url) {
    return new Promise(resolve => {
      const image = new Image()

      image.decoding = "async"

      if ("fetchPriority" in image) {
        image.fetchPriority = "low"
      }

      const finish = async () => {
        if (image.decode && image.naturalWidth > 0) {
          try {
            await image.decode()
          } catch {
            // Ошибка декодирования не должна останавливать очередь.
          }
        }

        resolve()
      }

      image.onload = finish
      image.onerror = resolve

      image.src = url

      if (image.complete) {
        finish()
      }
    })
  }
}
