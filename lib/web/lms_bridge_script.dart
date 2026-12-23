/// JavaScript-мост, устанавливаемый в каждую загруженную страницу LMS.
///
/// 1. Перехватывает нажатия на ссылки скачивания материалов и не даёт
///    WebView уйти в навигацию по вложению.
/// 2. Скачивает файл same-origin-запросом (с сессионной cookie WebView),
///    проверяет ответ и передаёт base64-фрагменты в нативное приложение.
/// Мост не имеет доступа к нативным API, кроме отправки JSON в канал
/// FortunaBridge, и работает только с URL `materials/<id>/download`.
const String lmsBridgeScript = r'''
(function () {
  if (window.__fortunaLmsInstalled) { return; }
  window.__fortunaLmsInstalled = true;

  var MAX_BYTES = 20971520;
  var CHUNK_CHARS = 262144;
  var DOWNLOAD_PATH = /^\/materials\/\d+\/download\/?$/;

  function post(payload) {
    try { window.FortunaBridge.postMessage(JSON.stringify(payload)); } catch (e) {}
  }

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

  post({ type: 'bridgeReady' });
})();
''';
