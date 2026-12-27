// Runs before the game. Three things a phone needs and the engine does not do.
(function () {
	var ua = navigator.userAgent;
	var iphone = /iPhone|iPod/.test(ua);
	var phone = iphone || /Android/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
	var alone = navigator.standalone === true || matchMedia('(display-mode: fullscreen)').matches || matchMedia('(display-mode: standalone)').matches;

	// 1. The size of the screen. An iPhone app opened while the phone is being turned keeps
	// the measures it had upright: a black frame as thick as the camera on three sides.
	// Full screen means the whole screen, whatever the page is told.
	function plain(name) {
		var d = Object.getOwnPropertyDescriptor(window, name) || Object.getOwnPropertyDescriptor(Window.prototype, name);
		return d && d.get ? function () { return d.get.call(window); } : null;
	}
	var width = plain('innerWidth'), height = plain('innerHeight');
	function size() {
		var w = width(), h = height();
		if (!(iphone && alone)) return [w, h];
		// Only the page itself knows which way it lies; the screen knows how big it really is.
		// A few bars' worth of difference is the mistake to correct, anything more is not ours.
		var a = Math.max(screen.width, screen.height), b = Math.min(screen.width, screen.height);
		var full = w > h ? [a, b] : [b, a];
		return Math.abs(full[0] - w) < 135 && Math.abs(full[1] - h) < 135 ? full : [w, h];
	}
	window.PF_SIZE = size;
	if (width && height) {
		Object.defineProperty(window, 'innerWidth', { configurable: true, get: function () { return size()[0]; } });
		Object.defineProperty(window, 'innerHeight', { configurable: true, get: function () { return size()[1]; } });
	}
	// Room to leave for camera, corners and home bar: left, top, right, bottom, in page pixels.
	// Lying down there is nothing above; both sides get the same, so the game stays centred.
	window.PF_SAFE = function () {
		var probe = document.getElementById('pf-safe');
		if (!probe) {
			if (!document.body) return '0,0,0,0';
			probe = document.createElement('div');
			probe.id = 'pf-safe';
			probe.style.cssText = 'position:fixed;visibility:hidden;pointer-events:none;left:0;top:0;width:0;height:0;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';
			document.body.appendChild(probe);
		}
		var c = getComputedStyle(probe), f = function (s) { return parseFloat(s) || 0; };
		var l = f(c.paddingLeft), t = f(c.paddingTop), r = f(c.paddingRight), b = f(c.paddingBottom), wh = size();
		if (wh[0] > wh[1]) {
			l = r = Math.min(Math.max(l, r), wh[0] * 0.08);
			t = 0;
			b = Math.min(b, 21) * 0.5;
		}
		return [l, t, r, b].join(',');
	};
	function settle() { window.scrollTo(0, 0); window.dispatchEvent(new Event('pf-size')); }
	['resize', 'orientationchange', 'pageshow'].forEach(function (n) {
		window.addEventListener(n, function () { [60, 300, 900].forEach(function (ms) { setTimeout(settle, ms); }); });
	});

	// 2. Three dots for every point is more than an eye sees on a phone and nine times the work.
	var ratio = plain('devicePixelRatio');
	if (phone && ratio) Object.defineProperty(window, 'devicePixelRatio', { configurable: true, get: function () { return Math.min(ratio(), 2); } });

	// 3. Twice a frame the engine asks the graphics card something it has just told it, and
	// everything stops until the answer comes back. Remember it instead.
	if (window.WebGL2RenderingContext) {
		var P = WebGL2RenderingContext.prototype;
		var ask = P.getParameter, bind = P.bindFramebuffer, drop = P.deleteFramebuffer, on = P.enable, off = P.disable;
		P.bindFramebuffer = function (target, fb) {
			if (target !== 0x8CA8) this.pfTarget = fb || null;
			return bind.call(this, target, fb);
		};
		P.deleteFramebuffer = function (fb) {
			if (fb && this.pfTarget === fb) this.pfTarget = null;
			return drop.call(this, fb);
		};
		P.enable = function (what) { if (what === 0xC11) this.pfCut = true; return on.call(this, what); };
		P.disable = function (what) { if (what === 0xC11) this.pfCut = false; return off.call(this, what); };
		P.getParameter = function (what) {
			if (what === 0x8CA6 && this.pfTarget !== undefined) return this.pfTarget;
			if (what === 0xC11) return this.pfCut === true;
			return ask.call(this, what);
		};
	}
})();

// Sending a picture made by the game. The phone's own sheet if it accepts, otherwise the
// picture on the page, to be kept with a long press.
window.PF_SHARE = function (base64, name, words, link) {
	var raw = atob(base64), bytes = new Uint8Array(raw.length);
	for (var i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
	var file = new File([bytes], name, { type: 'image/jpeg' });
	var what = { files: [file], text: words + ' ' + link };
	function page() {
		var old = document.getElementById('pf-card');
		if (old) old.remove();
		var box = document.createElement('div');
		box.id = 'pf-card';
		box.style.cssText = 'position:fixed;inset:0;z-index:50;background:rgba(8,7,7,.94);display:flex;align-items:center;justify-content:center;gap:28px;touch-action:auto';
		var img = new Image();
		img.src = URL.createObjectURL(file);
		img.style.cssText = 'height:88%;max-width:60%;object-fit:contain;-webkit-touch-callout:default;-webkit-user-select:auto;user-select:auto';
		var side = document.createElement('div');
		side.style.cssText = 'display:flex;flex-direction:column;gap:16px;font:600 17px system-ui;color:#e9e4d8;max-width:230px';
		function add(tag, label, action) {
			var b = document.createElement(tag);
			b.textContent = label;
			if (action) {
				b.style.cssText = 'font:700 18px system-ui;padding:14px 20px;border:0;border-radius:4px;background:#b3231d;color:#e9e4d8';
				b.onclick = action;
			}
			side.appendChild(b);
		}
		add('div', 'Tieni premuta la carta per salvarla.');
		if (navigator.canShare && navigator.canShare(what)) add('button', 'Manda', function () { navigator.share(what).catch(function () {}); });
		else add('button', 'Scarica', function () { var a = document.createElement('a'); a.href = img.src; a.download = name; a.click(); });
		add('button', 'Chiudi', function () { URL.revokeObjectURL(img.src); box.remove(); });
		box.appendChild(img);
		box.appendChild(side);
		['touchstart', 'touchmove', 'touchend', 'mousedown', 'mouseup'].forEach(function (e) { box.addEventListener(e, function (x) { x.stopPropagation(); }); });
		document.body.appendChild(box);
	}
	if (navigator.canShare && navigator.canShare(what) && navigator.maxTouchPoints > 0) {
		navigator.share(what).catch(function (e) { if (!e || e.name !== 'AbortError') page(); });
	} else page();
};
