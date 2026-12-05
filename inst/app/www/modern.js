(() => {
  document.addEventListener("click", (event) => {
    const button = event.target.closest(".hl-step[data-step]");
    if (button && window.Shiny) {
      Shiny.setInputValue("go_step", Number(button.dataset.step), { priority: "event" });
    }
  });

  $(document).one("shiny:connected", () => {
    Shiny.addCustomMessageHandler("hl-theme", (theme) => {
      document.body.dataset.theme = theme;
    });

    Shiny.addCustomMessageHandler("hl-language", ({ code, browse, placeholder }) => {
      document.documentElement.lang = code;
      const upload = document.getElementById("file").closest(".shiny-input-container");
      const button = upload.querySelector(".btn-file");
      const buttonText = Array.from(button.childNodes).find((node) =>
        node.nodeType === Node.TEXT_NODE && node.textContent.trim()
      );
      if (buttonText) buttonText.textContent = browse;
      upload.querySelector(".input-group input[readonly]").placeholder = placeholder;
    });

    let previous;
    Shiny.addCustomMessageHandler("hl-step", ({ step, about }) => {
      const buttons = document.querySelectorAll(".hl-step[data-step]");
      buttons.forEach((button) => {
        const active = !about && Number(button.dataset.step) === step;
        button.classList.toggle("active", active);
        if (active) button.setAttribute("aria-current", "step");
        else button.removeAttribute("aria-current");
      });
      const aboutButton = document.getElementById("go_about");
      aboutButton.classList.toggle("active", about);
      if (about) aboutButton.setAttribute("aria-current", "page");
      else aboutButton.removeAttribute("aria-current");

      document.getElementById("wizard-actions").hidden = about;
      document.getElementById("go_back").disabled = step === 1;
      document.getElementById("go_next").hidden = step === buttons.length;
      const view = about ? "about" : step;
      if (previous !== undefined && previous !== view) {
        requestAnimationFrame(() => {
          const heading = document.querySelector(".tab-pane.active .hl-page-heading h1");
          if (heading) {
            heading.focus({ preventScroll: true });
            window.scrollTo(0, 0);
          }
        });
      }
      previous = view;
    });
  });
})();
