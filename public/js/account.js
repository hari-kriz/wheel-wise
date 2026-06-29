// Account page: profile management + identity verification (Req 1, 2).
(function () {
  "use strict";

  var Auth = window.WheelWiseAuth;
  var sb = window.supabaseClient;
  var user = null;

  var msg = document.getElementById("msg");
  var kycMsg = document.getElementById("kyc-msg");
  var badge = document.getElementById("verif-badge");

  var MAX_PHOTO = 5 * 1024 * 1024;
  var MAX_DOC = 10 * 1024 * 1024;
  var PHOTO_TYPES = ["image/jpeg", "image/png"];
  var DOC_TYPES = ["image/jpeg", "image/png", "application/pdf"];

  function show(el, text, type) {
    el.textContent = text;
    el.className = "form-msg show " + type;
  }

  function renderBadge(status) {
    var labels = {
      verified: ["Verified", "badge-verified"],
      pending: ["Pending review", "badge-pending"],
      rejected: ["Rejected", "badge-rejected"],
      unverified: ["Unverified", "badge-unverified"],
    };
    var entry = labels[status] || labels.unverified;
    badge.textContent = entry[0];
    badge.className = "badge " + entry[1];
  }

  function fileExt(name) {
    var i = name.lastIndexOf(".");
    return i >= 0 ? name.slice(i) : "";
  }

  async function loadProfile() {
    var res = await Auth.getProfile(user.id);
    if (res.error) {
      show(msg, "Could not load your profile.", "error");
      return;
    }
    var p = res.data;
    document.getElementById("display_name").value = p.display_name || "";
    document.getElementById("phone").value = p.phone || "";
    document.getElementById("city").value = p.city || "";
    renderBadge(p.verification_status);
  }

  // ---- Save profile ----
  document.getElementById("profile-form").addEventListener("submit", async function (e) {
    e.preventDefault();
    msg.className = "form-msg";

    var name = document.getElementById("display_name").value.trim();
    var phone = document.getElementById("phone").value.trim();
    var city = document.getElementById("city").value.trim();
    var photoFile = document.getElementById("photo").files[0];

    var nameErr = Auth.validateDisplayName(name);
    if (nameErr) return show(msg, nameErr, "error");
    if (phone && Auth.validatePhone(phone)) return show(msg, Auth.validatePhone(phone), "error");

    var saveBtn = document.getElementById("save-btn");
    saveBtn.disabled = true;
    saveBtn.textContent = "Saving…";

    try {
      var fields = { display_name: name, phone: phone || null, city: city || null };

      if (photoFile) {
        if (PHOTO_TYPES.indexOf(photoFile.type) === -1) {
          return show(msg, "Profile photo must be JPEG or PNG.", "error");
        }
        if (photoFile.size > MAX_PHOTO) {
          return show(msg, "Profile photo must be 5 MB or smaller.", "error");
        }
        var path = user.id + "/avatar" + fileExt(photoFile.name);
        var up = await sb.storage
          .from("profile-photos")
          .upload(path, photoFile, { upsert: true, contentType: photoFile.type });
        if (up.error) return show(msg, "Photo upload failed: " + up.error.message, "error");
        var pub = sb.storage.from("profile-photos").getPublicUrl(path);
        fields.profile_photo_url = pub.data.publicUrl;
      }

      var updated = await Auth.updateProfile(user.id, fields);
      if (updated.error) return show(msg, updated.error, "error");
      show(msg, "Profile saved.", "success");
    } catch (err) {
      console.error(err);
      show(msg, "Something went wrong while saving.", "error");
    } finally {
      saveBtn.disabled = false;
      saveBtn.textContent = "Save profile";
    }
  });

  // ---- Submit identity document ----
  document.getElementById("kyc-form").addEventListener("submit", async function (e) {
    e.preventDefault();
    kycMsg.className = "form-msg";

    var docFile = document.getElementById("doc").files[0];
    if (!docFile) return show(kycMsg, "Please choose a document to upload.", "error");
    if (DOC_TYPES.indexOf(docFile.type) === -1) {
      return show(kycMsg, "Document must be JPEG, PNG, or PDF.", "error");
    }
    if (docFile.size > MAX_DOC) {
      return show(kycMsg, "Document must be 10 MB or smaller.", "error");
    }

    var kycBtn = document.getElementById("kyc-btn");
    kycBtn.disabled = true;
    kycBtn.textContent = "Uploading…";

    try {
      var path = user.id + "/id-" + Date.now() + fileExt(docFile.name);
      var up = await sb.storage
        .from("identity-docs")
        .upload(path, docFile, { upsert: false, contentType: docFile.type });
      if (up.error) return show(kycMsg, "Upload failed: " + up.error.message, "error");

      var ins = await sb
        .from("identity_documents")
        .insert({ user_id: user.id, storage_path: path });
      if (ins.error) return show(kycMsg, ins.error.message, "error");

      renderBadge("pending");
      show(kycMsg, "Document submitted. We'll review it shortly.", "success");
      document.getElementById("kyc-form").reset();
    } catch (err) {
      console.error(err);
      show(kycMsg, "Something went wrong during upload.", "error");
    } finally {
      kycBtn.disabled = false;
      kycBtn.textContent = "Submit for verification";
    }
  });

  // ---- Logout ----
  document.getElementById("logout-btn").addEventListener("click", async function (e) {
    e.preventDefault();
    await Auth.signOut();
    window.location.href = "login.html";
  });

  // ---- Init ----
  (async function init() {
    user = await Auth.requireAuth("login.html");
    if (user) await loadProfile();
  })();
})();
