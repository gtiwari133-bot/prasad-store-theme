(function () {
  'use strict';

  /* ─── Cart state ─────────────────────────────────────────────── */
  var cartState = { items: [], total_price: 0 };

  function formatMoney(cents) {
    return '₹' + (cents / 100).toLocaleString('en-IN', { minimumFractionDigits: 0 });
  }

  function fetchCart(cb) {
    fetch('/cart.js', { headers: { 'Content-Type': 'application/json' } })
      .then(function (r) { return r.json(); })
      .then(function (data) { cartState = data; if (cb) cb(data); })
      .catch(function (e) { console.error('Cart fetch error', e); });
  }

  function updateCartBadge(count) {
    var badge = document.getElementById('chaat-cart-count');
    if (!badge) return;
    badge.textContent = count || 0;
    badge.style.display = count > 0 ? 'flex' : 'none';
  }

  /* ─── Cart drawer ────────────────────────────────────────────── */
  var drawerEl = document.getElementById('chaat-cart-drawer');
  var overlayEl = document.getElementById('chaat-cart-overlay');

  function openCartDrawer() {
    fetchCart(renderCartDrawer);
    if (drawerEl) drawerEl.classList.add('is-open');
    if (overlayEl) overlayEl.classList.add('is-open');
    document.body.style.overflow = 'hidden';
  }

  function closeCartDrawer() {
    if (drawerEl) drawerEl.classList.remove('is-open');
    if (overlayEl) overlayEl.classList.remove('is-open');
    document.body.style.overflow = '';
  }

  function renderCartDrawer(cart) {
    var emptyEl  = document.getElementById('chaat-cart-empty');
    var itemsEl  = document.getElementById('chaat-cart-items');
    var footerEl = document.getElementById('chaat-cart-footer');
    var subtotalEl = document.getElementById('chaat-cart-subtotal');

    if (!emptyEl || !itemsEl) return;

    if (!cart.items || cart.items.length === 0) {
      emptyEl.style.display = 'block';
      itemsEl.style.display = 'none';
      if (footerEl) footerEl.style.display = 'none';
      return;
    }

    emptyEl.style.display = 'none';
    itemsEl.style.display = 'block';
    if (footerEl) footerEl.style.display = 'block';
    if (subtotalEl) subtotalEl.textContent = formatMoney(cart.total_price);

    itemsEl.innerHTML = cart.items.map(function (item) {
      return '<div class="chaat-cart-item" data-line="' + item.line + '">' +
        '<img src="' + (item.image || '') + '" alt="' + (item.title || '') + '" class="chaat-cart-item__img">' +
        '<div class="chaat-cart-item__info">' +
          '<p class="chaat-cart-item__title">' + (item.product_title || item.title) + '</p>' +
          (item.variant_title && item.variant_title !== 'Default Title' ? '<p class="chaat-cart-item__variant">' + item.variant_title + '</p>' : '') +
          '<div class="chaat-cart-item__row">' +
            '<div class="chaat-cart-item__qty">' +
              '<button class="chaat-cart-qty-btn" data-key="' + item.key + '" data-delta="-1">−</button>' +
              '<span>' + item.quantity + '</span>' +
              '<button class="chaat-cart-qty-btn" data-key="' + item.key + '" data-delta="1">+</button>' +
            '</div>' +
            '<span class="chaat-cart-item__price">' + formatMoney(item.line_price) + '</span>' +
          '</div>' +
        '</div>' +
        '<button class="chaat-cart-item__remove" data-key="' + item.key + '" aria-label="Remove">✕</button>' +
      '</div>';
    }).join('');

    /* Qty / remove handlers */
    itemsEl.querySelectorAll('.chaat-cart-qty-btn').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var key = btn.dataset.key;
        var delta = parseInt(btn.dataset.delta, 10);
        var item = cart.items.find(function (i) { return i.key === key; });
        if (!item) return;
        updateCartItem(key, item.quantity + delta);
      });
    });

    itemsEl.querySelectorAll('.chaat-cart-item__remove').forEach(function (btn) {
      btn.addEventListener('click', function () {
        updateCartItem(btn.dataset.key, 0);
      });
    });
  }

  function updateCartItem(key, qty) {
    fetch('/cart/change.js', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ id: key, quantity: qty })
    })
      .then(function (r) { return r.json(); })
      .then(function (cart) {
        cartState = cart;
        updateCartBadge(cart.item_count);
        renderCartDrawer(cart);
      })
      .catch(function (e) { console.error('Cart update error', e); });
  }

  /* ─── Add to cart ────────────────────────────────────────────── */
  function addToCart(variantId, qty, productTitle) {
    fetch('/cart/add.js', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ id: variantId, quantity: qty || 1 })
    })
      .then(function (r) { return r.json(); })
      .then(function () {
        fetchCart(function (cart) {
          updateCartBadge(cart.item_count);
          openCartDrawer();
        });
        showToast((productTitle || 'Item') + ' added to bag 🛍️');
      })
      .catch(function (e) {
        console.error('Add to cart error', e);
        showToast('Could not add item — please try again.');
      });
  }

  /* ─── Toast ──────────────────────────────────────────────────── */
  function showToast(msg) {
    var existing = document.getElementById('chaat-toast');
    if (existing) existing.remove();
    var toast = document.createElement('div');
    toast.id = 'chaat-toast';
    toast.className = 'chaat-toast';
    toast.textContent = msg;
    document.body.appendChild(toast);
    requestAnimationFrame(function () {
      toast.classList.add('is-visible');
    });
    setTimeout(function () {
      toast.classList.remove('is-visible');
      setTimeout(function () { toast.remove(); }, 300);
    }, 3000);
  }

  /* ─── Mobile nav ─────────────────────────────────────────────── */
  function initMobileNav() {
    var trigger = document.getElementById('chaat-nav-trigger');
    var drawer  = document.getElementById('chaat-mobile-nav');
    var close   = document.getElementById('chaat-mobile-nav-close');
    var overlay = document.getElementById('chaat-mobile-nav-overlay');

    if (!trigger || !drawer) return;

    function openNav() {
      drawer.classList.add('is-open');
      if (overlay) overlay.classList.add('is-open');
      document.body.style.overflow = 'hidden';
    }
    function closeNav() {
      drawer.classList.remove('is-open');
      if (overlay) overlay.classList.remove('is-open');
      document.body.style.overflow = '';
    }

    trigger.addEventListener('click', openNav);
    if (close) close.addEventListener('click', closeNav);
    if (overlay) overlay.addEventListener('click', closeNav);
  }

  /* ─── Announcement bar rotation ─────────────────────────────── */
  function initAnnouncement() {
    var items = document.querySelectorAll('.chaat-announce-item');
    if (items.length <= 1) return;
    var current = 0;
    setInterval(function () {
      items[current].classList.remove('is-active');
      current = (current + 1) % items.length;
      items[current].classList.add('is-active');
    }, 4000);
  }

  /* ─── ATC buttons (delegated) ────────────────────────────────── */
  function initAtcButtons() {
    document.addEventListener('click', function (e) {
      var btn = e.target.closest('.chaat-atc-btn');
      if (!btn) return;
      var variantId = btn.dataset.variantId;
      var title = btn.dataset.productTitle || '';
      if (!variantId) return;
      btn.disabled = true;
      btn.textContent = 'Adding…';
      addToCart(parseInt(variantId, 10), 1, title);
      setTimeout(function () {
        btn.disabled = false;
        btn.textContent = btn.dataset.originalText || '🛒 Add to Bag';
      }, 1200);
    });

    /* Store original text before any mutation */
    document.querySelectorAll('.chaat-atc-btn').forEach(function (b) {
      b.dataset.originalText = b.textContent;
    });
  }

  /* ─── Cart icon trigger ──────────────────────────────────────── */
  function initCartTrigger() {
    var trigger = document.getElementById('chaat-cart-trigger');
    if (trigger) trigger.addEventListener('click', openCartDrawer);
    var closeBtn = document.getElementById('chaat-cart-close');
    if (closeBtn) closeBtn.addEventListener('click', closeCartDrawer);
    if (overlayEl) overlayEl.addEventListener('click', closeCartDrawer);
  }

  /* ─── Size pill switching (collection cards) ─────────────────── */
  function initSizePills() {
    document.addEventListener('click', function (e) {
      var pill = e.target.closest('.chaat-card__size-pill');
      if (!pill) return;
      var group = pill.closest('.chaat-card__sizes');
      if (!group) return;
      group.querySelectorAll('.chaat-card__size-pill').forEach(function (p) {
        p.classList.remove('is-active');
      });
      pill.classList.add('is-active');
    });
  }

  /* ─── Horizontal scroll arrows ──────────────────────────────── */
  function initCarouselArrows() {
    document.querySelectorAll('.chaat-carousel__track').forEach(function (track) {
      var prev = track.parentElement.querySelector('.chaat-carousel__arrow--prev');
      var next = track.parentElement.querySelector('.chaat-carousel__arrow--next');
      if (prev) prev.addEventListener('click', function () { track.scrollBy({ left: -320, behavior: 'smooth' }); });
      if (next) next.addEventListener('click', function () { track.scrollBy({ left: 320, behavior: 'smooth' }); });
    });
  }

  /* ─── Countdown timer ────────────────────────────────────────── */
  function initCountdown() {
    var el = document.getElementById('chaat-countdown');
    if (!el) return;
    function tick() {
      var now = new Date();
      var eod = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59);
      var diff = Math.max(0, eod - now);
      var h = Math.floor(diff / 3600000);
      var m = Math.floor((diff % 3600000) / 60000);
      var s = Math.floor((diff % 60000) / 1000);
      el.textContent = String(h).padStart(2,'0') + ':' + String(m).padStart(2,'0') + ':' + String(s).padStart(2,'0');
    }
    tick();
    setInterval(tick, 1000);
  }

  /* ─── Newsletter footer ──────────────────────────────────────── */
  function initNewsletter() {
    var btn = document.querySelector('.chaat-footer__email-btn');
    if (!btn) return;
    btn.addEventListener('click', function () {
      var input = btn.previousElementSibling;
      if (!input || !input.value.includes('@')) {
        showToast('Please enter a valid email address.');
        return;
      }
      showToast('Thanks for subscribing! 🎉');
      input.value = '';
    });
  }

  /* ─── Boot ───────────────────────────────────────────────────── */
  document.addEventListener('DOMContentLoaded', function () {
    fetchCart(function (cart) { updateCartBadge(cart.item_count); });
    initCartTrigger();
    initAtcButtons();
    initMobileNav();
    initAnnouncement();
    initSizePills();
    initCarouselArrows();
    initCountdown();
    initNewsletter();
  });

})();
