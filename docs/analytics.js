// Google Analytics for this website only (the app has none). Nothing is loaded from Google
// until the visitor says yes, and they can change their mind on the privacy page.
(function () {
  var ID = "G-G3TPSFZMLQ"; // the Measurement ID; if empty, nothing is asked or counted
  var PATH = "/just-pray/";
  if (!ID) return;

  var choice = null;
  try { choice = localStorage.getItem("analytics"); } catch (e) {}

  function gtag() { window.dataLayer.push(arguments); }

  function start() {
    if (window.dataLayer) return;
    window.dataLayer = [];
    gtag("js", new Date());
    gtag("config", ID, {
      cookie_path: PATH,
      allow_google_signals: false,
      allow_ad_personalization_signals: false
    });
    // the counts are for the real site, not a preview
    if (location.hostname !== "samurun.github.io") return;
    var s = document.createElement("script");
    s.async = true;
    s.src = "https://www.googletagmanager.com/gtag/js?id=" + ID;
    document.head.appendChild(s);
  }

  function stop() {
    window["ga-disable-" + ID] = true;
    document.cookie.split("; ").forEach(function (c) {
      var name = c.split("=")[0];
      if (name.indexOf("_ga") !== 0) return;
      ["", "; domain=" + location.hostname].forEach(function (domain) {
        document.cookie = name + "=; max-age=0; path=" + PATH + domain;
      });
    });
  }

  function choose(yes) {
    choice = yes ? "yes" : "no";
    try { localStorage.setItem("analytics", choice); } catch (e) {}
    var bar = document.querySelector(".consent");
    if (bar) bar.remove();
    if (!yes) stop();
    else if (window["ga-disable-" + ID]) location.reload();
    else start();
    show();
  }

  function ask() {
    var bar = document.createElement("div");
    bar.className = "consent";
    bar.setAttribute("role", "region");
    bar.setAttribute("aria-label", "Cookies / คุกกี้");
    bar.innerHTML =
      '<p><span lang="th">ขอนับจำนวนผู้เข้าชมเว็บนี้ด้วยคุกกี้ของ Google Analytics ได้ไหม ตัวแอปไม่มีการเก็บข้อมูล <a href="privacy.html#website">อ่านเพิ่ม</a></span>' +
      '<span lang="en">May we count visits to this website with Google Analytics cookies? The app itself collects nothing. <a href="privacy.html#website-en">Learn more</a></span></p>' +
      '<div><button class="lang" type="button" data-no><span lang="th">ไม่อนุญาต</span><span lang="en">No</span></button>' +
      '<button class="lang" type="button" data-yes><span lang="th">อนุญาต</span><span lang="en">Allow</span></button></div>';
    bar.querySelector("[data-no]").onclick = function () { choose(false); };
    bar.querySelector("[data-yes]").onclick = function () { choose(true); };
    document.body.appendChild(bar);
  }

  // the switch on the privacy page
  function show() {
    document.querySelectorAll("[data-analytics]").forEach(function (box) {
      box.hidden = !choice;
      box.querySelectorAll("[data-state]").forEach(function (x) { x.hidden = x.dataset.state !== choice; });
      box.querySelector("button").onclick = function () { choose(choice !== "yes"); };
    });
  }

  if (choice === "yes") start();

  document.addEventListener("DOMContentLoaded", function () {
    if (!choice) ask();
    show();
    document.querySelectorAll("a[download]").forEach(function (a) {
      a.addEventListener("click", function () {
        if (choice === "yes") gtag("event", "download_apk", { file_name: a.href.split("/").pop() });
      });
    });
  });
})();
