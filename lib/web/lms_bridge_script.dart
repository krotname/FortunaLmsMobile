/// JavaScript-мост, устанавливаемый в каждую загруженную страницу LMS.
///
/// 1. Перехватывает нажатия на ссылки скачивания материалов и не даёт
///    WebView уйти в навигацию по вложению.
/// 2. Скачивает файл same-origin-запросом (с сессионной cookie WebView),
///    проверяет ответ и передаёт base64-фрагменты в нативное приложение.
/// 3. На узких экранах улучшает мобильную вёрстку действующей LMS:
///    таблицы Vaadin Grid превращаются в карточки, чтобы все столбцы и
///    кнопка «Открыть» были доступны без горизонтальной прокрутки;
///    ссылки на экране входа получают светлую подложку поверх декоративных
///    кругов. На широких экранах исходная вёрстка не меняется.
/// Мост не имеет доступа к нативным API, кроме отправки JSON в канал
/// FortunaBridge, и работает только с URL `materials/<id>/download`.
const String lmsBridgeScript = r'''
(function () {
  if (window.__fortunaLmsInstalled) { return; }
  window.__fortunaLmsInstalled = true;

  var MAX_BYTES = 20971520;
  var CHUNK_CHARS = 262144;
  var DOWNLOAD_PATH = /^\/materials\/\d+\/download\/?$/;
  var MOBILE_QUERY = '(max-width: 820px)';

  function post(payload) {
    try { window.FortunaBridge.postMessage(JSON.stringify(payload)); } catch (e) {}
  }

  // ---------------------------------------------------------------------
  // Мобильная вёрстка.
  // ---------------------------------------------------------------------
  function injectMobileStyles() {
    if (document.getElementById('fortuna-mobile-css')) { return; }
    var style = document.createElement('style');
    style.id = 'fortuna-mobile-css';
    style.textContent = [
      '@media (max-width: 820px) {',
      '  .lms-auth-link { background: #ffffff !important; }',
      '  .fortuna-mobile-grid { display: flex; flex-direction: column; gap: 12px; margin: 14px 0 10px; width: 100%; }',
      '  .fortuna-mobile-card { background: #ffffff; border: 1px solid #e1dbf2; border-radius: 16px; padding: 14px 14px 12px; box-shadow: 0 2px 10px rgba(45,50,47,0.06); box-sizing: border-box; }',
      '  .fortuna-mobile-card__title { font-size: 17px; font-weight: 700; line-height: 1.32; color: #1d1b2e; margin: 0 0 8px; overflow-wrap: anywhere; }',
      '  .fortuna-mobile-card__row { display: flex; gap: 10px; justify-content: space-between; align-items: baseline; font-size: 14px; line-height: 1.38; padding: 3px 0; color: #4d485f; }',
      '  .fortuna-mobile-card__label { color: #77718a; flex: 0 0 auto; }',
      '  .fortuna-mobile-card__value { text-align: right; color: #1d1b2e; font-weight: 600; overflow-wrap: anywhere; }',
      '  .fortuna-mobile-card__action { margin-top: 10px; }',
      '  .fortuna-mobile-card__action a, .fortuna-mobile-card__action button { display: block; width: 100%; box-sizing: border-box; text-align: center; background: #5b2de0 !important; color: #ffffff !important; border-radius: 999px; padding: 11px 16px; font-weight: 600; font-size: 15px; line-height: 1.25; text-decoration: none; border: 0; }',
      '  .fortuna-mobile-card__action a:hover { text-decoration: none; }',
      '  vaadin-grid[data-fortuna-mobile] { display: none !important; }',
      '}',
    ].join('\n');
    (document.head || document.documentElement).appendChild(style);
  }

  function cellText(cell) {
    return String((cell.innerText || cell.textContent || '')).replace(/\s+/g, ' ').trim();
  }

  function hasControl(cell) {
    return !!(cell.querySelector && cell.querySelector('a,button,input,select,textarea'));
  }

  function addInfoRow(card, label, value) {
    if (!label || !value) { return; }
    var row = document.createElement('div');
    row.className = 'fortuna-mobile-card__row';
    var l = document.createElement('span');
    l.className = 'fortuna-mobile-card__label';
    l.textContent = label;
    var v = document.createElement('span');
    v.className = 'fortuna-mobile-card__value';
    v.textContent = value;
    row.appendChild(l);
    row.appendChild(v);
    card.appendChild(row);
  }

  function restoreGrids() {
    var cards = document.querySelectorAll('.fortuna-mobile-grid');
    for (var i = 0; i < cards.length; i++) { cards[i].parentNode.removeChild(cards[i]); }
    var grids = document.querySelectorAll('vaadin-grid[data-fortuna-mobile]');
    for (var j = 0; j < grids.length; j++) { delete grids[j].dataset.fortunaMobile; }
  }

  function enhanceGrids() {
    if (!window.matchMedia(MOBILE_QUERY).matches) {
      restoreGrids();
      return;
    }
    var grids = document.querySelectorAll('vaadin-grid');
    for (var g = 0; g < grids.length; g++) {
      var grid = grids[g];
      if (grid.dataset.fortunaMobile === 'done') { continue; }
      var children = Array.prototype.slice.call(grid.children);
      var columns = children.filter(function (el) { return el.tagName === 'VAADIN-GRID-COLUMN'; });
      var cells = children.filter(function (el) { return el.tagName === 'VAADIN-GRID-CELL-CONTENT'; });
      var count = columns.length;
      if (count < 2 || cells.length < count * 2) { continue; }
      var headers = cells.slice(0, count).map(cellText);
      var rows = [];
      for (var i = count; i + count <= cells.length; i += count) {
        var row = cells.slice(i, i + count);
        var isEmpty = row.every(function (c) { return !cellText(c) && !hasControl(c); });
        if (!isEmpty) { rows.push(row); }
      }
      if (!rows.length) { continue; }

      var titleIndex = 0;
      for (var t = 0; t < headers.length; t++) {
        if (!/^(позиция|№|#|номер)$/i.test(headers[t])) { titleIndex = t; break; }
      }
      var wrap = document.createElement('div');
      wrap.className = 'fortuna-mobile-grid';
      rows.forEach(function (row) {
        var card = document.createElement('div');
        card.className = 'fortuna-mobile-card';
        var title = document.createElement('div');
        title.className = 'fortuna-mobile-card__title';
        var titleText = cellText(row[titleIndex]);
        if (titleIndex > 0) {
          var prefix = (headers[0] ? headers[0] + ' ' : '') + cellText(row[0]);
          titleText = (prefix ? prefix + ': ' : '') + titleText;
        }
        title.textContent = titleText || headers[titleIndex] || 'Материал';
        card.appendChild(title);
        for (var j = 0; j < row.length; j++) {
          if (j === titleIndex) { continue; }
          // Числовая позиция уже вошла в заголовок карточки урока.
          if (titleIndex > 0 && j === 0) { continue; }
          var cell = row[j];
          var text = cellText(cell);
          var controls = Array.prototype.slice.call(cell.querySelectorAll('a,button'));
          if (controls.length) {
            var controlText = controls.map(function (n) { return String(n.innerText || '').trim(); }).join(' ');
            var plain = text;
            controls.forEach(function (n) {
              var nt = String(n.innerText || '').trim();
              if (nt) { plain = plain.replace(nt, ''); }
            });
            plain = plain.replace(/\s+/g, ' ').trim();
            if (plain) { addInfoRow(card, headers[j] || '', plain); }
            var action = document.createElement('div');
            action.className = 'fortuna-mobile-card__action';
            controls.forEach(function (n) {
              var clone = n.cloneNode(true);
              if (clone.tagName === 'BUTTON') { clone.removeAttribute('disabled'); }
              action.appendChild(clone);
            });
            card.appendChild(action);
          } else if (text) {
            addInfoRow(card, headers[j] || '', text);
          }
        }
        wrap.appendChild(card);
      });
      grid.parentNode.insertBefore(wrap, grid);
      grid.dataset.fortunaMobile = 'done';
    }
  }

  function scheduleEnhance() {
    window.setTimeout(function () {
      try { injectMobileStyles(); enhanceGrids(); } catch (e) {}
    }, 80);
  }

  // ---------------------------------------------------------------------
  // Скачивание материалов урока.
  // ---------------------------------------------------------------------
  function parseFilename(disposition) {
    if (!disposition) { return ''; }
    var star = /filename\*\s*=\s*(?:UTF-8'')?([^;]+)/i.exec(disposition);
    if (star) {
      try { return decodeURIComponent(star[1].trim().replace(/^"|"$/g, '')); } catch (e) {}
    }
    var quoted = /filename\s*=\s*"([^"]+)"/i.exec(disposition);
    if (quoted) {
      try { return decodeURIComponent(quoted[1]); } catch (e) { return quoted[1]; }
    }
    var plain = /filename\s*=\s*([^;]+)/i.exec(disposition);
    if (plain) { return plain[1].trim().replace(/^"|"$/g, ''); }
    return '';
  }

  function fallbackName(linkText) {
    var text = String(linkText || '').replace(/\s*\([^)]*\)\s*$/, '').trim();
    return text && text.length <= 180 ? text : '';
  }

  document.addEventListener('click', function (event) {
    var target = event.target;
    var anchor = target && target.closest ? target.closest('a[href]') : null;
    if (!anchor) { return; }
    var url;
    try { url = new URL(anchor.getAttribute('href'), window.location.href); } catch (e) { return; }
    if (url.origin === window.location.origin && DOWNLOAD_PATH.test(url.pathname)) {
      event.preventDefault();
      event.stopPropagation();
      post({
        type: 'downloadRequest',
        url: url.href,
        name: fallbackName(anchor.innerText || anchor.textContent || '')
      });
    }
  }, true);

  window.FortunaLmsDownload = {
    start: async function (id, url) {
      try {
        if (typeof id !== 'string' || !/^[a-z0-9-]{1,80}$/.test(id)) {
          post({ type: 'error', id: String(id || ''), code: 'BAD_ID', message: 'invalid id' });
          return;
        }
        var parsed;
        try { parsed = new URL(url); } catch (e) {
          post({ type: 'error', id: id, code: 'BLOCKED', message: 'invalid url' });
          return;
        }
        if (parsed.protocol !== 'https:' || parsed.hostname !== 'lms.school-fortuna.ru' || !DOWNLOAD_PATH.test(parsed.pathname)) {
          post({ type: 'error', id: id, code: 'BLOCKED', message: 'blocked url' });
          return;
        }
        var response = await fetch(parsed.href, {
          method: 'GET',
          credentials: 'same-origin',
          cache: 'no-store',
          redirect: 'follow'
        });
        var finalPath = '';
        try { finalPath = new URL(response.url).pathname; } catch (e) {}
        if (finalPath === '/login' || finalPath.indexOf('/login/') === 0) {
          post({ type: 'error', id: id, code: 'AUTH', message: 'login required' });
          return;
        }
        if (response.status === 401 || response.status === 403) {
          post({ type: 'error', id: id, code: 'DENIED', message: 'HTTP ' + response.status });
          return;
        }
        if (!response.ok) {
          post({ type: 'error', id: id, code: 'HTTP', message: 'HTTP ' + response.status });
          return;
        }
        var contentType = (response.headers.get('content-type') || '').toLowerCase();
        if (contentType.indexOf('text/html') === 0) {
          post({ type: 'error', id: id, code: 'AUTH', message: 'login required' });
          return;
        }
        var blob = await response.blob();
        if (blob.size > MAX_BYTES) {
          post({ type: 'error', id: id, code: 'TOO_LARGE', message: 'file is too large' });
          return;
        }
        var name = parseFilename(response.headers.get('content-disposition') || '');
        post({
          type: 'downloadStart',
          id: id,
          name: name,
          mime: contentType || blob.type || 'application/octet-stream',
          size: blob.size
        });
        var reader = new FileReader();
        reader.onerror = function () {
          post({ type: 'error', id: id, code: 'READ', message: 'read failed' });
        };
        reader.onload = function () {
          var result = String(reader.result || '');
          var comma = result.indexOf(',');
          var b64 = comma >= 0 ? result.slice(comma + 1) : '';
          var seq = 0;
          for (var i = 0; i < b64.length; i += CHUNK_CHARS) {
            post({ type: 'chunk', id: id, seq: seq, data: b64.slice(i, i + CHUNK_CHARS) });
            seq += 1;
          }
          post({ type: 'done', id: id, chunks: seq });
        };
        reader.readAsDataURL(blob);
      } catch (err) {
        post({ type: 'error', id: id, code: 'NETWORK', message: String((err && err.message) || err) });
      }
    }
  };

  // Улучшения вёрстки применяются после отрисовки страницы и при SPA-переходах.
  injectMobileStyles();
  scheduleEnhance();
  if (document.body) {
    var observer = new MutationObserver(function () {
      if (window.__fortunaEnhanceTimer) { window.clearTimeout(window.__fortunaEnhanceTimer); }
      window.__fortunaEnhanceTimer = window.setTimeout(function () {
        try { injectMobileStyles(); enhanceGrids(); } catch (e) {}
      }, 220);
    });
    observer.observe(document.body, { childList: true, subtree: true });
  }
  var resizeTimer = null;
  window.addEventListener('resize', function () {
    if (resizeTimer) { window.clearTimeout(resizeTimer); }
    resizeTimer = window.setTimeout(function () {
      try { injectMobileStyles(); enhanceGrids(); } catch (e) {}
    }, 160);
  });

  post({ type: 'bridgeReady' });
})();
''';
