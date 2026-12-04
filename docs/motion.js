// Apple-style motion: scroll reveals, scroll-linked hero, glass nav, smooth FAQ, icon tilt.
// Everything is skipped when the visitor asks for reduced motion.
(function () {
  var reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  if (reduced) return;
  var root = document.documentElement;
  root.classList.add("motion");

  function clamp(v, a, b) { return Math.min(b, Math.max(a, v)); }

  document.addEventListener("DOMContentLoaded", function () {
    var nav = document.querySelector(".nav");
    var hero = document.querySelector(".hero");
    var shots = document.querySelector(".shots");

    // 1. hero intro: stagger children, then let them settle so hovers have no delay
    if (hero) {
      Array.prototype.forEach.call(hero.children, function (el, i) { el.style.setProperty("--i", i); });
    }
    requestAnimationFrame(function () {
      requestAnimationFrame(function () { root.classList.add("ready"); });
    });
    setTimeout(function () { root.classList.add("settled"); }, 1800);

    // 2. reveal on scroll, staggered within each group
    var groups = [
      ["h2, .sub", false],
      [".shots img", true],
      [".grid .card", true],
      [".compare .card", true],
      [".compare li", true],
      [".faq details", true],
      [".doc > div > *", false]
    ];
    var targets = [];
    groups.forEach(function (g) {
      var els = document.querySelectorAll(g[0]);
      var n = 0, lastParent = null;
      Array.prototype.forEach.call(els, function (el) {
        if (el.closest(".hero")) return;
        if (el.parentElement !== lastParent) { n = 0; lastParent = el.parentElement; }
        // screenshots: count per language so both sets stagger from zero
        if (g[1]) el.style.setProperty("--d", el.matches(".shots img") ? (n++ % 4) : n++);
        el.setAttribute("data-reveal", "");
        targets.push(el);
      });
    });

    function done(el) {
      // once shown, drop the reveal rules so hover transitions run without delay
      el.addEventListener("transitionend", function end(e) {
        if (e.propertyName !== "opacity") return;
        el.removeEventListener("transitionend", end);
        el.removeAttribute("data-reveal");
        el.classList.remove("in");
      });
      el.classList.add("in");
    }

    if ("IntersectionObserver" in window) {
      var io = new IntersectionObserver(function (entries) {
        entries.forEach(function (e) {
          if (e.isIntersecting) { done(e.target); io.unobserve(e.target); }
        });
      }, { rootMargin: "0px 0px -8% 0px", threshold: 0.12 });
      targets.forEach(function (el) { io.observe(el); });
    } else {
      targets.forEach(done);
    }

    // elements of the other language were display:none; reveal the ones now on screen
    window.addEventListener("langchange", function () {
      document.querySelectorAll("[data-reveal]").forEach(function (el) {
        var r = el.getBoundingClientRect();
        if (r.width && r.top < innerHeight && r.bottom > 0) done(el);
      });
    });

    // 3. scroll-linked: glass nav, hero recedes, screenshots grow into place
    var ticking = false;
    function onScroll() {
      ticking = false;
      var y = window.scrollY;
      if (nav) nav.classList.toggle("scrolled", y > 8);
      if (hero) hero.style.setProperty("--p", clamp(y / (hero.offsetHeight || 1), 0, 1).toFixed(3));
      if (shots) {
        var r = shots.getBoundingClientRect();
        var t = clamp((innerHeight - r.top) / (innerHeight * 0.65), 0, 1);
        shots.style.setProperty("--s", (0.9 + 0.1 * t).toFixed(3));
      }
    }
    window.addEventListener("scroll", function () {
      if (!ticking) { ticking = true; requestAnimationFrame(onScroll); }
    }, { passive: true });
    window.addEventListener("resize", onScroll);
    onScroll();

    // 4. FAQ: animate the answer open and closed instead of snapping
    document.querySelectorAll(".faq details").forEach(function (d) {
      var s = d.querySelector("summary");
      var body = d.querySelector("summary + p");
      if (!s || !body) return;
      var anim = null;
      s.addEventListener("click", function (e) {
        e.preventDefault();
        if (anim) anim.cancel();
        var opening = !d.open || d.classList.contains("closing");
        if (opening) {
          d.classList.remove("closing");
          d.open = true;
          var h = body.scrollHeight;
          anim = body.animate(
            [{ height: "0px", opacity: 0, marginTop: "0px" }, { height: h + "px", opacity: 1, marginTop: "10px" }],
            { duration: 420, easing: "cubic-bezier(.16,1,.3,1)" });
        } else {
          d.classList.add("closing");
          anim = body.animate(
            [{ height: body.offsetHeight + "px", opacity: 1, marginTop: "10px" }, { height: "0px", opacity: 0, marginTop: "0px" }],
            { duration: 300, easing: "cubic-bezier(.4,0,.2,1)" });
          anim.onfinish = function () { d.open = false; d.classList.remove("closing"); };
        }
        anim.addEventListener("finish", function () { anim = null; });
      });
    });

    // 5. app icon tilts toward the pointer (mouse / trackpad only)
    var icon = document.querySelector(".hero .icon");
    if (icon && window.matchMedia("(hover: hover) and (pointer: fine)").matches) {
      icon.addEventListener("pointermove", function (e) {
        var r = icon.getBoundingClientRect();
        var x = (e.clientX - r.left) / r.width - 0.5;
        var y = (e.clientY - r.top) / r.height - 0.5;
        icon.style.transform = "perspective(600px) rotateX(" + (-y * 18) + "deg) rotateY(" + (x * 18) + "deg) scale(1.06)";
      });
      icon.addEventListener("pointerleave", function () { icon.style.transform = ""; });
    }
  });
})();
