// Micro-interactions, with GSAP and ScrollTrigger served from this site (vendor/), so the
// page still makes no requests anywhere else. Skipped entirely for reduced motion, and the
// page shows as plain if GSAP fails to load.
(function () {
  var root = document.documentElement;
  if (!window.matchMedia || matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  // Hides what is about to animate in (style.css), before the first paint.
  root.classList.add("motion");

  // GSAP loads with defer, so it is ready by DOMContentLoaded.
  document.addEventListener("DOMContentLoaded", function () {
    var gsap = window.gsap, ST = window.ScrollTrigger;
    if (!gsap || !ST) { root.classList.remove("motion"); return; }
    gsap.registerPlugin(ST);

    var fine = matchMedia("(hover: hover) and (pointer: fine)").matches;
    var $ = function (s) { return document.querySelector(s); };
    var all = function (s) { return gsap.utils.toArray(s); };
    var nav = $(".nav"), hero = $(".hero"), shots = $(".shots");

    // 1. hero: the icon drops in with a little spin, then the rest rises out of a blur
    if (hero) {
      var icon = hero.querySelector(".icon");
      var intro = gsap.timeline({ defaults: { ease: "expo.out", duration: 1.1 } });
      if (icon) {
        intro.fromTo(icon, { autoAlpha: 0, scale: 0.4, rotation: -24, y: 24 },
          { autoAlpha: 1, scale: 1, rotation: 0, y: 0, duration: 1, ease: "back.out(1.7)" });
      }
      intro.fromTo(hero.querySelectorAll(":scope > :not(.icon)"),
        { autoAlpha: 0, y: 30, filter: "blur(10px)" },
        { autoAlpha: 1, y: 0, filter: "blur(0px)", stagger: 0.09, clearProps: "filter,transform" }, "-=0.65");
      // the "no ads" badge gives a small nod once it's in
      intro.to(".hero .badge", { scale: 1.08, duration: 0.22, ease: "power2.out", yoyo: true, repeat: 1 }, "-=0.6");
      intro.add(function () { tilt(icon); });

      // then it recedes as you scroll past
      gsap.to(hero, {
        y: 60, scale: 0.92, autoAlpha: 0, ease: "none", transformOrigin: "50% 0",
        scrollTrigger: { trigger: hero, start: "top top", end: "bottom top", scrub: 0.4 }
      });
    }

    // 2. nav: clear at the top, glass once you scroll, with a thin reading-progress line
    if (nav) {
      var bar = document.createElement("div");
      bar.className = "progress";
      bar.setAttribute("aria-hidden", "true");
      nav.appendChild(bar);
      gsap.fromTo(bar, { scaleX: 0 }, {
        scaleX: 1, ease: "none",
        scrollTrigger: { start: 0, end: "max", scrub: 0.3 }
      });
      ST.create({
        start: 0, end: "max",
        onUpdate: function (self) { nav.classList.toggle("scrolled", self.scroll() > 8); }
      });
      nav.classList.toggle("scrolled", scrollY > 8);
    }

    // 3. reveal on scroll: rise, sharpen and fade in, staggered within each batch.
    // Elements of the hidden language reveal at once, so switching language shows them as is.
    function reveal(selector, from, extra) {
      var els = all(selector).filter(function (el) { return !el.closest(".hero"); });
      if (!els.length) return;
      gsap.set(els, from);
      ST.batch(els, {
        start: "top bottom-=40", once: true,
        onEnter: function (batch) {
          gsap.to(batch, Object.assign({
            autoAlpha: 1, x: 0, y: 0, scale: 1, filter: "blur(0px)",
            duration: 1, ease: "expo.out", stagger: 0.09, overwrite: "auto",
            clearProps: "filter,transform"
          }, extra || {}));
        }
      });
    }
    reveal("h2, .sub", { y: 36, filter: "blur(6px)" });
    reveal(".shots img", { y: 80, scale: 0.96 }, { duration: 1.2 });
    reveal(".grid .card", { y: 40, filter: "blur(6px)" });
    reveal(".faq details", { y: 24 });
    reveal(".doc > div > *", { y: 24, filter: "blur(4px)" });

    // 4. screenshots: the strip grows into place as it scrolls in
    if (shots) {
      gsap.fromTo(shots, { scale: 0.9 }, {
        scale: 1, ease: "none", transformOrigin: "50% 0",
        scrollTrigger: { trigger: shots, start: "top bottom", end: "top 35%", scrub: 0.4 }
      });
    }

    // 5. no-ads comparison: the cards rise, then their rows follow; ours pops and glows
    all(".compare .card").forEach(function (card, i) {
      var us = card.classList.contains("us");
      var rows = card.querySelectorAll("li");
      gsap.set(card, { y: 40 });
      gsap.set(rows, us ? { scale: 0.85, x: -8 } : { x: -16 });
      ST.create({
        trigger: card, start: "top bottom-=40", once: true,
        onEnter: function () {
          gsap.timeline({ delay: i * 0.12 })
            .to(card, { autoAlpha: 1, y: 0, duration: 1, ease: "expo.out", clearProps: "transform" })
            .to(rows, {
              autoAlpha: 1, x: 0, scale: 1, stagger: 0.08, duration: us ? 0.6 : 0.5,
              ease: us ? "back.out(2.2)" : "power3.out", clearProps: "transform"
            }, "-=0.7")
            .add(function () { if (us) card.classList.add("glow"); });
        }
      });
    });

    // 6. cards lean toward the pointer and their emoji wiggles (mouse / trackpad only)
    if (fine) {
      all(".card").forEach(function (card) {
        var ico = card.querySelector(".ico");
        var rx = gsap.quickTo(card, "rotationX", { duration: 0.5, ease: "power3" });
        var ry = gsap.quickTo(card, "rotationY", { duration: 0.5, ease: "power3" });
        var lift = gsap.quickTo(card, "y", { duration: 0.5, ease: "power3" });
        var flat = card.closest(".compare") ? 0.5 : 1; // the comparison cards lean less
        gsap.set(card, { transformPerspective: 900 });
        card.addEventListener("pointerenter", function () {
          lift(-6 * flat);
          if (ico) {
            gsap.fromTo(ico, { rotation: 0 }, {
              keyframes: { rotation: [0, -16, 12, -6, 0], scale: [1, 1.3, 1.22, 1.2, 1.2] },
              duration: 0.7, ease: "power1.inOut", overwrite: true
            });
          }
        });
        card.addEventListener("pointermove", function (e) {
          var r = card.getBoundingClientRect();
          rx(-((e.clientY - r.top) / r.height - 0.5) * 6 * flat);
          ry(((e.clientX - r.left) / r.width - 0.5) * 6 * flat);
        });
        card.addEventListener("pointerleave", function () {
          rx(0); ry(0); lift(0);
          if (ico) gsap.to(ico, { scale: 1, rotation: 0, duration: 0.6, ease: "elastic.out(1, 0.5)", overwrite: true });
        });
      });

      // screenshots lift toward you
      all(".shots img").forEach(function (img) {
        img.addEventListener("pointerenter", function () {
          gsap.to(img, { y: -10, scale: 1.03, duration: 0.5, ease: "power3.out", overwrite: "auto" });
        });
        img.addEventListener("pointerleave", function () {
          gsap.to(img, { y: 0, scale: 1, duration: 0.6, ease: "power3.out", overwrite: "auto" });
        });
      });
    }

    // 7. buttons: the download button leans toward the pointer; presses squish and spring back,
    // with a ripple from where you pressed
    all(".cta:not(.ghost), .lang").forEach(function (btn) {
      var magnetic = fine && btn.classList.contains("cta");
      var xTo = magnetic && gsap.quickTo(btn, "x", { duration: 0.6, ease: "power3" });
      var yTo = magnetic && gsap.quickTo(btn, "y", { duration: 0.6, ease: "power3" });
      if (fine) {
        btn.addEventListener("pointerenter", function () {
          gsap.to(btn, { scale: 1.05, duration: 0.35, ease: "power3.out" });
        });
      }
      if (magnetic) {
        btn.addEventListener("pointermove", function (e) {
          var r = btn.getBoundingClientRect();
          xTo((e.clientX - r.left - r.width / 2) * 0.25);
          yTo((e.clientY - r.top - r.height / 2) * 0.35);
        });
      }
      btn.addEventListener("pointerleave", function () {
        if (magnetic) { xTo(0); yTo(0); }
        gsap.to(btn, { scale: 1, duration: 0.6, ease: "elastic.out(1, 0.45)" });
      });
      btn.addEventListener("pointerdown", function (e) {
        gsap.to(btn, { scale: 0.93, duration: 0.12, ease: "power2.out" });
        var r = btn.getBoundingClientRect();
        var ring = document.createElement("span");
        ring.className = "ripple";
        ring.setAttribute("aria-hidden", "true");
        btn.appendChild(ring);
        var size = Math.max(r.width, r.height) * 2.2;
        gsap.fromTo(ring,
          { width: size, height: size, x: e.clientX - r.left - size / 2, y: e.clientY - r.top - size / 2, scale: 0, opacity: 0.35 },
          { scale: 1, opacity: 0, duration: 0.7, ease: "power2.out", onComplete: function () { ring.remove(); } });
      });
      btn.addEventListener("pointerup", function () {
        gsap.to(btn, { scale: fine ? 1.05 : 1, duration: 0.7, ease: "elastic.out(1, 0.35)" });
      });
    });

    // the language label flips over as it changes
    var lang = $(".lang");
    if (lang) {
      lang.addEventListener("click", function () {
        gsap.fromTo(lang.children, { rotationX: -90, autoAlpha: 0 },
          { rotationX: 0, autoAlpha: 1, duration: 0.5, ease: "back.out(2)", transformPerspective: 200 });
      });
    }

    // 8. FAQ: the answer opens and closes smoothly instead of snapping
    all(".faq details").forEach(function (d) {
      var s = d.querySelector("summary");
      var body = d.querySelector("summary + p");
      if (!s || !body) return;
      s.addEventListener("click", function (e) {
        e.preventDefault();
        gsap.killTweensOf(body);
        if (!d.open || d.classList.contains("closing")) {
          d.classList.remove("closing");
          d.open = true;
          gsap.fromTo(body, { height: 0, autoAlpha: 0, marginTop: 0 }, {
            height: "auto", autoAlpha: 1, marginTop: 10, duration: 0.5, ease: "expo.out", clearProps: "all"
          });
        } else {
          d.classList.add("closing");
          gsap.to(body, {
            height: 0, autoAlpha: 0, marginTop: 0, duration: 0.3, ease: "power2.inOut",
            onComplete: function () { d.open = false; d.classList.remove("closing"); gsap.set(body, { clearProps: "all" }); }
          });
        }
      });
    });

    // 9. the app icon tilts toward the pointer (after its intro, mouse / trackpad only)
    function tilt(icon) {
      if (!icon || !fine) return;
      gsap.set(icon, { transformPerspective: 600 });
      var rx = gsap.quickTo(icon, "rotationX", { duration: 0.4, ease: "power3" });
      var ry = gsap.quickTo(icon, "rotationY", { duration: 0.4, ease: "power3" });
      icon.addEventListener("pointermove", function (e) {
        var r = icon.getBoundingClientRect();
        rx(-((e.clientY - r.top) / r.height - 0.5) * 18);
        ry(((e.clientX - r.left) / r.width - 0.5) * 18);
        gsap.to(icon, { scale: 1.06, duration: 0.4, ease: "power3.out", overwrite: "auto" });
      });
      icon.addEventListener("pointerleave", function () {
        rx(0); ry(0);
        gsap.to(icon, { scale: 1, duration: 0.8, ease: "elastic.out(1, 0.4)", overwrite: "auto" });
      });
    }

    // the page reflows when the language changes; measure the scroll positions again
    window.addEventListener("langchange", function () { ST.refresh(); });
  });
})();
