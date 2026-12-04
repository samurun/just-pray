// เลือกภาษา: ค่าที่ผู้ใช้เคยเลือก > ภาษาของเบราว์เซอร์ (ไทย) > อังกฤษ
(function () {
  var saved = null;
  try { saved = localStorage.getItem("lang"); } catch (e) {}
  var lang = saved || ((navigator.language || "").toLowerCase().indexOf("th") === 0 ? "th" : "en");
  document.documentElement.lang = lang;

  window.toggleLang = function () {
    var next = document.documentElement.lang === "th" ? "en" : "th";
    document.documentElement.lang = next;
    try { localStorage.setItem("lang", next); } catch (e) {}
    document.title = document.documentElement.dataset["title" + next.charAt(0).toUpperCase() + next.slice(1)] || document.title;
  };

  document.addEventListener("DOMContentLoaded", function () {
    var t = document.documentElement.dataset["title" + lang.charAt(0).toUpperCase() + lang.slice(1)];
    if (t) document.title = t;
  });
})();
