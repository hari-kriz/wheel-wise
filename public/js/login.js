// Log-in page logic.
(function () {
  "use strict";

  var form = document.getElementById("login-form");
  var msg = document.getElementById("msg");
  var btn = document.getElementById("submit-btn");

  function showMsg(text, type) {
    msg.textContent = text;
    msg.className = "form-msg show " + type;
  }

  form.addEventListener("submit", async function (e) {
    e.preventDefault();
    msg.className = "form-msg";

    var email = document.getElementById("email").value.trim();
    var password = document.getElementById("password").value;

    btn.disabled = true;
    btn.textContent = "Logging in…";

    try {
      var res = await window.WheelWiseAuth.signIn(email, password);
      if (res.error) {
        showMsg(res.error, "error");
        return;
      }
      window.location.href = "account.html";
    } catch (err) {
      console.error(err);
      showMsg("Something went wrong. Please try again.", "error");
    } finally {
      btn.disabled = false;
      btn.textContent = "Log in";
    }
  });
})();
