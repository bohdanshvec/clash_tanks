
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.root = document.documentElement

    // Включаем игровую полноэкранную CSS-компоновку.
    this.root.classList.add(
      "native-game-mode",
      "mobile-game-fullscreen"
    )

    // Просим существующий контроллер пересчитать масштаб поля.
    window.dispatchEvent(new Event("resize"))

    this.lockLandscape()
  }

  disconnect() {
    // Выключаем режим именно при уходе со страницы боя.
    this.root.classList.remove(
      "native-game-mode",
      "mobile-game-fullscreen"
    )

    this.root.style.removeProperty("--game-scale")

    this.unlockOrientation()

    window.dispatchEvent(new Event("resize"))
  }

  async lockLandscape() {
    try {
      const orientation = window.screen?.orientation

      if (typeof orientation?.lock === "function") {
        await orientation.lock("landscape")
      }
    } catch (error) {
      // Если WebView не поддерживает блокировку,
      // игровая компоновка всё равно останется активной.
    }
  }

  unlockOrientation() {
    try {
      window.screen?.orientation?.unlock?.()
    } catch (error) {
      // Разблокировка может быть недоступна в WebView.
    }
  }
}
