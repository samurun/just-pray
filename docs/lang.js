// เลือกภาษา: ค่าที่ผู้ใช้เคยเลือก > ภาษาของเบราว์เซอร์ (ไทย) > อังกฤษ
(function () {
  var saved = null;
  try { saved = localStorage.getItem("lang"); } catch (e) {}
  var lang = saved || ((navigator.language || "").toLowerCase().indexOf("th") === 0 ? "th" : "en");
  document.documentElement.lang = lang;

  function apply(next) {
    document.documentElement.lang = next;
    try { localStorage.setItem("lang", next); } catch (e) {}
    document.title = document.documentElement.dataset["title" + next.charAt(0).toUpperCase() + next.slice(1)] || document.title;
    window.dispatchEvent(new Event("langchange"));
  }

  window.toggleLang = function () {
    var next = document.documentElement.lang === "th" ? "en" : "th";
    var calm = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    // crossfade the whole page where the browser supports View Transitions
    if (document.startViewTransition && !calm) {
      document.startViewTransition(function () { apply(next); });
    } else {
      apply(next);
    }
  };

  document.addEventListener("DOMContentLoaded", function () {
    var t = document.documentElement.dataset["title" + lang.charAt(0).toUpperCase() + lang.slice(1)];
    if (t) document.title = t;
  });
})();
