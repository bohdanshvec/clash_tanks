
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button"]

  connect() {
    this.scheduleLayout = this.scheduleLayout.bind(this)
    this.handleFullscreenChange = this.handleFullscreenChange.bind(this)
    this.handleTurboRender = this.handleTurboRender.bind(this)

    this.mobileModeActive =
      this.element.classList.contains("mobile-game-fullscreen")

    this.layoutFrame = null
    this.gameObserver = null
    this.observedGameContent = null

    document.addEventListener("fullscreenchange", this.handleFullscreenChange)
    document.addEventListener("turbo:render", this.handleTurboRender)
    document.addEventListener("turbo:load", this.handleTurboRender)

    window.addEventListener("resize", this.scheduleLayout)
    window.addEventListener("orientationchange", this.scheduleLayout)
    window.visualViewport?.addEventListener("resize", this.scheduleLayout)

    this.syncGameState()
    this.updateButton()
  }

  disconnect() {
    document.removeEventListener("fullscreenchange", this.handleFullscreenChange)
    document.removeEventListener("turbo:render", this.handleTurboRender)
    document.removeEventListener("turbo:load", this.handleTurboRender)

    window.removeEventListener("resize", this.scheduleLayout)
    window.removeEventListener("orientationchange", this.scheduleLayout)
    window.visualViewport?.removeEventListener("resize", this.scheduleLayout)

    if (this.layoutFrame) {
      window.cancelAnimationFrame(this.layoutFrame)
      this.layoutFrame = null
    }

    this.gameObserver?.disconnect()
    this.gameObserver = null
    this.observedGameContent = null

    this.clearMobileLayout()
  }

  buttonTargetConnected(button) {
    this.updateButtonElement(button)
  }

  // --------------------------------------------------
  // Кнопка полноэкранного режима
  // --------------------------------------------------

  async toggle() {
    if (this.isMobileDevice()) {
      await this.toggleMobileMode()
      return
    }

    try {
      if (document.fullscreenElement) {
        await document.exitFullscreen()
      } else {
        await document.documentElement.requestFullscreen()
      }
    } catch (error) {
      console.error("Site fullscreen error:", error)
    }

    this.updateButton()
  }

  async toggleMobileMode() {
    if (this.mobileModeActive) {
      this.deactivateMobileMode()

      if (document.fullscreenElement) {
        try {
          await document.exitFullscreen()
        } catch (error) {
          console.error("Site fullscreen exit error:", error)
        }
      }

      this.updateButton()
      return
    }

    this.mobileModeActive = true
    this.syncGameState()
    this.updateButton()

    await this.enterNativeFullscreen()

    this.relayoutSoon()
    this.updateButton()
  }

  async enterNativeFullscreen() {
    const root = document.documentElement

    if (typeof root.requestFullscreen !== "function") return

    try {
      await root.requestFullscreen({ navigationUI: "hide" })
    } catch (error) {
      console.info("Native fullscreen unavailable; using mobile layout.")
      return
    }
  }

  // --------------------------------------------------
  // Вход в fullscreen из мобильной браузерной версии
  // --------------------------------------------------

  async enterBrowserFullscreen(event) {
    event.stopPropagation()

    if (!this.isMobileDevice()) return
    if (this.element.classList.contains("native-game-mode")) return
    if (!this.element.querySelector(".game")) return

    // Вход разрешён только в горизонтальном положении.
    if (!window.matchMedia("(orientation: landscape)").matches) return

    if (document.fullscreenElement) return

    const root = document.documentElement

    if (typeof root.requestFullscreen !== "function") {
      console.info("Browser fullscreen API is unavailable.")
      return
    }

    try {
      await root.requestFullscreen({
        navigationUI: "hide"
      })

      this.relayoutSoon()
    } catch (error) {
      console.info("Browser fullscreen unavailable:", error)
    }
  }

  isMobileDevice() {
    return (
      window.matchMedia("(pointer: coarse)").matches ||
      window.matchMedia("(hover: none)").matches
    )
  }

  // --------------------------------------------------
  // Состояние страницы с игрой
  // --------------------------------------------------

  syncGameState() {
    const game = this.element.querySelector(".game")
    const wasMobileGame = this.mobileModeActive

    const nativeModeActive =
      this.element.classList.contains("native-game-mode")

    // Автоматически включаем CSS-режим на мобильном браузере.
    // Нативная версия продолжает использовать свой контроллер.
    if (nativeModeActive) {
      this.mobileModeActive = false
    } else {
      this.mobileModeActive =
        Boolean(game) && this.isMobileDevice()
    }

    const fullscreenActive =
      Boolean(game) && (this.mobileModeActive || nativeModeActive)

    this.element.classList.toggle(
      "mobile-game-fullscreen",
      fullscreenActive
    )

    // При уходе со страницы мобильной игры
    // возвращаем обычный режим браузера.
    if (!game) {
      this.clearMobileLayout()

      if (
        wasMobileGame &&
        !nativeModeActive &&
        document.fullscreenElement
      ) {
        document.exitFullscreen().catch((error) => {
          console.info("Browser fullscreen exit error:", error)
        })
      }
    }

    this.observeGameContent()
    this.scheduleLayout()
  }

  // Turbo Stream заменяет содержимое #game-content.
  // После каждой замены пересчитываем масштаб.
  observeGameContent() {
    const content = document.getElementById("game-content")

    if (content === this.observedGameContent) return

    this.gameObserver?.disconnect()
    this.gameObserver = null
    this.observedGameContent = content

    if (!content) return

    this.gameObserver = new MutationObserver(() => {
      this.scheduleLayout()
    })

    this.gameObserver.observe(content, { childList: true })
  }

  handleTurboRender() {
    this.syncGameState()
    this.updateButton()
  }

  handleFullscreenChange() {
    // Не выключаем мобильную CSS-компоновку:
    // после выхода из fullscreen кнопка должна появиться снова.
    this.updateButton()
    this.relayoutSoon()
  }

  // --------------------------------------------------
  // Масштабирование игровой композиции
  // --------------------------------------------------

  scheduleLayout() {
    if (this.layoutFrame) return

    this.layoutFrame = window.requestAnimationFrame(() => {
      this.layoutFrame = null
      this.resizeMobileLayout()
    })
  }

  // Размеры окна на Android меняются с задержкой.
  relayoutSoon() {
    this.scheduleLayout()

    ;[150, 400, 800].forEach((delay) => {
      window.setTimeout(this.scheduleLayout, delay)
    })
  }

  resizeMobileLayout() {
    if (
      !this.mobileModeActive &&
      !this.element.classList.contains("native-game-mode")
    ) return

    const game = this.element.querySelector(".game")
    const gameContent = game?.querySelector(".game-content")

    if (!game || !gameContent) return

    // offsetWidth/offsetHeight не зависят от CSS transform.
    const contentWidth = gameContent.offsetWidth
    const contentHeight = gameContent.offsetHeight

    const gameStyles = window.getComputedStyle(game)

    const paddingLeft = parseFloat(gameStyles.paddingLeft) || 0
    const paddingRight = parseFloat(gameStyles.paddingRight) || 0
    const paddingTop = parseFloat(gameStyles.paddingTop) || 0
    const paddingBottom = parseFloat(gameStyles.paddingBottom) || 0

    const availableWidth = game.clientWidth - paddingLeft - paddingRight
    const availableHeight = game.clientHeight - paddingTop - paddingBottom

    if (
      contentWidth <= 0 ||
      contentHeight <= 0 ||
      availableWidth <= 0 ||
      availableHeight <= 0
    ) {
      return
    }

    // Единый коэффициент для всей игровой композиции.
    const scale = Math.min(
      availableWidth / contentWidth,
      availableHeight / contentHeight,
      1
    )

    this.element.style.setProperty(
      "--game-scale",
      String(Math.floor(scale * 1000) / 1000)
    )
  }

  deactivateMobileMode() {
    this.mobileModeActive = false
    this.element.classList.remove("mobile-game-fullscreen")

    this.clearMobileLayout()
  }

  clearMobileLayout() {
    this.element.style.removeProperty("--game-scale")
  }

  // --------------------------------------------------
  // Синхронизация обычной кнопки
  // --------------------------------------------------

  updateButton() {
    this.buttonTargets.forEach((button) => {
      this.updateButtonElement(button)
    })
  }

  updateButtonElement(button) {
    const active =
      document.fullscreenElement === document.documentElement ||
      this.mobileModeActive

    button.textContent = active
      ? "Звичайний режим"
      : "На весь екран"

    button.setAttribute("aria-pressed", String(active))
  }
}
