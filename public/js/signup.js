// Sign-up page logic.
(function () {
  "use strict";

  var form = document.getElementById("signup-form");
  var msg = document.getElementById("msg");
  var btn = document.getElementById("submit-btn");

  function showMsg(text, type) {
    msg.textContent = text;
    msg.className = "form-msg show " + type;
  }

  form.addEventListener("submit", async function (e) {
    e.preventDefault();
    msg.className = "form-msg";

    var name = document.getElementById("name").value;
    var email = document.getElementById("email").value.trim();
    var password = document.getElementById("password").value;

    btn.disabled = true;
    btn.textContent = "Creating account…";

    try {
      var res = await window.WheelWiseAuth.signUp(email, password, name);
      if (res.error) {
        showMsg(res.error, "error");
        return;
      }

      // If email confirmation is enabled, there is no active session yet.
      var hasSession = res.data && res.data.session;
      if (hasSession) {
        showMsg("Account created. Redirecting…", "success");
        setTimeout(function () {
          window.location.href = "account.html";
        }, 800);
      } else {
        showMsg(
          "Account created. Check your email to confirm your address, then log in.",
          "success"
        );
        form.reset();
      }
    } catch (err) {
      console.error(err);
      showMsg("Something went wrong. Please try again.", "error");
    } finally {
      btn.disabled = false;
      btn.textContent = "Sign up";
    }
  });
})();
