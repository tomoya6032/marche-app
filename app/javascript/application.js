// app/javascript/application.js

import { Application } from "@hotwired/stimulus";
import AutoSliderController from "controllers/auto_slider_controller";

const application = Application.start();
application.register("auto-slider", AutoSliderController);

function initializeMenuToggle() {
  const menuToggle = document.querySelector(".menu-toggle");
  const spnav = document.querySelector(".spnav");
  if (menuToggle && spnav) {
    menuToggle.addEventListener("click", () => {
      spnav.classList.toggle("active");
    });
  }
}

// DOMContentLoadedで初期化
document.addEventListener("DOMContentLoaded", initializeMenuToggle);

// 即座に実行（ページが既に読み込み済みの場合）
if (document.readyState !== 'loading') {
  initializeMenuToggle();
}

