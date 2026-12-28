import 'dart:convert';

/// Colours of the reading page, as CSS values.
class ReaderColors {
  const ReaderColors({
    required this.stage,
    required this.panel,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.dark,
  });

  final String stage;
  final String panel;
  final String ink;
  final String muted;
  final String line;
  final String accent;
  final bool dark;

  /// The page's CSS variables, to apply at load and when the theme changes.
  Map<String, String> get variables => {
        '--stage': stage,
        '--panel': panel,
        '--ink': ink,
        '--muted': muted,
        '--line': line,
        '--accent': accent,
        '--on-accent': dark ? '#2A1608' : '#FFFFFF',
        '--shadow': dark
            ? '0 10px 34px rgba(0,0,0,.55)'
            : '0 8px 28px rgba(74,44,10,.16)',
        'color-scheme': dark ? 'dark' : 'light',
      };
}

/// Words shown inside the reading page.
class ReaderLabels {
  const ReaderLabels({
    required this.pages,
    required this.contents,
    required this.preparing,
    required this.failed,
  });

  final String pages;
  final String contents;
  final String preparing;
  final String failed;
}

/// The page a document is read in on web and Windows: pages laid out like
/// paper, with a side panel of page thumbnails and contents.
///
/// The app sends the file's bytes in (see `DocumentFrame`) and drives the page
/// with `reader.command`; the page reports back as JSON messages.
String buildReaderHtml({
  required bool word,
  required ReaderColors colors,
  required ReaderLabels labels,
  int startPage = 1,
}) {
  // "<" is escaped so that no value can close the script element.
  final config = jsonEncode({
    'word': word,
    'startPage': startPage,
    'pages': labels.pages,
    'contents': labels.contents,
    'preparing': labels.preparing,
    'failed': labels.failed,
  }).replaceAll('<', r'\u003c');

  final library = word
      ? 'https://cdnjs.cloudflare.com/ajax/libs/mammoth/1.8.0/mammoth.browser.min.js'
      : 'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js';

  final variables = [
    for (final entry in colors.variables.entries)
      '${entry.key}: ${entry.value};',
  ].join(' ');

  return '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
  :root { $variables }
  * { box-sizing: border-box; }
  html, body { margin: 0; padding: 0; height: 100%; overflow: hidden;
    background: var(--stage); color: var(--ink);
    font-family: "Segoe UI", system-ui, -apple-system, Roboto, sans-serif; }
  ::-webkit-scrollbar { width: 12px; height: 12px; }
  ::-webkit-scrollbar-thumb { background: var(--line); border-radius: 8px;
    border: 3px solid transparent; background-clip: padding-box; }
  ::-webkit-scrollbar-thumb:hover { background: var(--muted);
    background-clip: padding-box; }
  ::-webkit-scrollbar-track, ::-webkit-scrollbar-corner { background: transparent; }

  #app { display: flex; height: 100%; position: relative; }

  #panel { width: 232px; flex: none; display: none; flex-direction: column;
    background: var(--panel); border-right: 1px solid var(--line); }
  #panel.open { display: flex; }
  #tabs { display: flex; gap: 4px; margin: 12px 12px 8px; padding: 4px;
    border: 1px solid var(--line); border-radius: 12px; }
  #tabs button { flex: 1; border: 0; border-radius: 8px; padding: 7px 4px;
    background: transparent; color: var(--muted); font: 600 13px inherit;
    font-family: inherit; cursor: pointer; }
  #tabs button.on { background: var(--accent); color: var(--on-accent); }
  .list { flex: 1; overflow: auto; padding: 6px 10px 24px; display: none; }
  .list.on { display: block; }

  .thumb { display: block; margin: 0 auto 6px; padding: 8px 8px 4px; border: 0;
    background: transparent; cursor: pointer; border-radius: 10px;
    color: var(--muted); font: 12px "Segoe UI", system-ui, sans-serif; }
  .thumb .sheet { display: block; width: 128px; background: #fff;
    border-radius: 3px; overflow: hidden; outline: 2px solid transparent;
    box-shadow: 0 3px 10px rgba(0,0,0,.28); }
  .thumb canvas { display: block; width: 100%; height: 100%; }
  .thumb span.num { display: block; margin-top: 7px; }
  .thumb:hover .sheet { outline-color: var(--muted); }
  .thumb.on .sheet { outline-color: var(--accent); }
  .thumb.on span.num { color: var(--ink); font-weight: 700; }

  .entry { display: flex; gap: 8px; width: 100%; text-align: left; border: 0;
    background: transparent; color: var(--muted); cursor: pointer;
    padding: 8px 10px; border-radius: 8px; line-height: 1.35;
    font: 13px "Segoe UI", system-ui, sans-serif; }
  .entry:hover { background: var(--stage); color: var(--ink); }
  .entry .label { flex: 1; }
  .entry .at { font-variant-numeric: tabular-nums; opacity: .7; }
  .entry.on { color: var(--ink); box-shadow: inset 3px 0 var(--accent);
    background: var(--stage); }

  #stage { flex: 1; min-width: 0; overflow: auto; position: relative;
    outline: none; padding: 24px 24px 56px; }
  .page { margin: 0 auto 6px; background: #fff; border-radius: 4px;
    box-shadow: var(--shadow); overflow: hidden; }
  .page canvas { display: block; }
  .folio { text-align: center; color: var(--muted); font-size: 12px;
    margin: 0 0 20px; font-variant-numeric: tabular-nums; }

  #paper { display: none; max-width: 820px; min-height: 100%; margin: 0 auto;
    padding: 72px 80px 96px; background: #fff; color: #241a12;
    border-radius: 4px; box-shadow: var(--shadow);
    font: 17px/1.75 Cambria, Georgia, "Times New Roman", serif;
    overflow-wrap: break-word; }
  #paper h1, #paper h2, #paper h3, #paper h4 { color: #4A2C0A; line-height: 1.3;
    margin: 1.6em 0 .6em; }
  #paper h1:first-child, #paper h2:first-child { margin-top: 0; }
  #paper p { margin: 0 0 1em; }
  #paper img { max-width: 100%; height: auto; }
  #paper a { color: #8a5a10; }
  #paper table { border-collapse: collapse; max-width: 100%; margin: 1.2em 0; }
  #paper td, #paper th { border: 1px solid #d9cdb8; padding: 7px 11px;
    vertical-align: top; }
  #paper blockquote { margin: 1.2em 0; padding: 2px 20px;
    border-left: 3px solid #F0C040; color: #5c4a38; }

  #status { position: absolute; inset: 0; display: flex; flex-direction: column;
    gap: 16px; align-items: center; justify-content: center; padding: 24px;
    text-align: center; color: var(--muted); font-size: 14px;
    background: var(--stage); z-index: 5; }
  .spinner { width: 38px; height: 38px; border-radius: 50%;
    border: 3px solid var(--line); border-top-color: var(--accent);
    animation: turn .8s linear infinite; }
  @keyframes turn { to { transform: rotate(360deg); } }

  @media (max-width: 720px) {
    #panel { position: absolute; top: 0; bottom: 0; left: 0; z-index: 4;
      box-shadow: var(--shadow); }
    #stage { padding: 10px 8px 40px; }
    #paper { padding: 28px 22px 48px; font-size: 16px; }
  }
</style>
<script src="$library"></script>
</head>
<body>
<div id="app">
  <aside id="panel">
    <div id="tabs">
      <button id="tab-pages" type="button"></button>
      <button id="tab-contents" type="button"></button>
    </div>
    <div id="thumbs" class="list"></div>
    <div id="toc" class="list"></div>
  </aside>
  <div id="stage" tabindex="0"><div id="paper"></div></div>
</div>
<div id="status"><div class="spinner" id="spinner"></div><div id="note"></div></div>
<script>
(function() {
  var config = $config;
  var byId = function(id) { return document.getElementById(id); };
  var stage = byId('stage'), panel = byId('panel'), paper = byId('paper');
  var thumbs = byId('thumbs'), toc = byId('toc');
  byId('tab-pages').textContent = config.pages;
  byId('tab-contents').textContent = config.contents;
  byId('note').textContent = config.preparing;

  function send(message) {
    var text = JSON.stringify(message);
    // Windows declares the channel with "const", which is not on "window".
    if (typeof ReaderHost !== 'undefined') ReaderHost.postMessage(text);
    else parent.postMessage(text, '*');
  }

  function fail(detail) {
    byId('status').style.display = 'flex';
    byId('spinner').style.display = 'none';
    byId('note').textContent = config.failed + (detail ? ' ' + detail : '');
    send({ type: 'error', message: String(detail || '') });
  }

  // ---- The file, handed over by the app ------------------------------------
  var pieces = [], gotFile;
  var fileBytes = new Promise(function(resolve) { gotFile = resolve; });

  window.reader = {
    chunk: function(base64) {
      var raw = atob(base64), bytes = new Uint8Array(raw.length);
      for (var i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
      pieces.push(bytes);
    },
    done: function() {
      var length = pieces.reduce(function(n, p) { return n + p.length; }, 0);
      var all = new Uint8Array(length), at = 0;
      pieces.forEach(function(p) { all.set(p, at); at += p.length; });
      pieces = [];
      gotFile(all.buffer);
    },
    command: function(c) {
      if (c.cmd === 'goTo') goTo(c.value);
      else if (c.cmd === 'step') goTo(current + c.value);
      else if (c.cmd === 'zoomBy') setZoom(zoom * c.value);
      else if (c.cmd === 'zoomReset') setZoom(1);
      else if (c.cmd === 'theme') {
        for (var name in c.value) {
          document.documentElement.style.setProperty(name, c.value[name]);
        }
      }
      else if (c.cmd === 'togglePanel') setPanel(!panel.classList.contains('open'));
    }
  };

  window.addEventListener('message', function(e) {
    if (e.source !== parent || !e.data) return;
    if (e.data.fileBytes) gotFile(e.data.fileBytes);
    else if (e.data.cmd) reader.command(e.data);
  });

  // ---- Shared state ---------------------------------------------------------
  var zoom = 1, current = 1, count = 0, hasPanel = false;

  function setPanel(open) {
    open = open && hasPanel;
    if (panel.classList.contains('open') === open) return;
    var keep = position();
    panel.classList.toggle('open', open);
    send({ type: 'panel', open: open });
    relayout(keep);
    if (open) showCurrent();
  }

  function setTab(name) {
    byId('tab-pages').classList.toggle('on', name === 'pages');
    byId('tab-contents').classList.toggle('on', name === 'contents');
    thumbs.classList.toggle('on', name === 'pages');
    toc.classList.toggle('on', name === 'contents');
    showCurrent();
  }
  byId('tab-pages').onclick = function() { setTab('pages'); };
  byId('tab-contents').onclick = function() { setTab('contents'); };

  function addEntry(title, level, at, open) {
    var entry = document.createElement('button');
    entry.type = 'button';
    entry.className = 'entry';
    entry.style.paddingLeft = (10 + level * 14) + 'px';
    var label = document.createElement('span');
    label.className = 'label';
    label.textContent = title;
    entry.appendChild(label);
    if (at) {
      var number = document.createElement('span');
      number.className = 'at';
      number.textContent = at;
      entry.appendChild(number);
    }
    entry.onclick = function() {
      open();
      if (window.innerWidth <= 720) setPanel(false);
    };
    toc.appendChild(entry);
    return entry;
  }

  function setZoom(value) {
    value = Math.min(3, Math.max(0.5, Math.round(value * 100) / 100));
    if (value === zoom) return;
    var keep = position();
    zoom = value;
    send({ type: 'zoom', zoom: zoom });
    relayout(keep);
  }

  function ready(tab) {
    byId('status').style.display = 'none';
    send({ type: 'loaded', pages: config.word ? 0 : count, panel: hasPanel });
    if (hasPanel) {
      setTab(tab);
      setPanel(window.innerWidth >= 1000);
    }
    stage.focus();
  }

  var frame = 0;
  stage.addEventListener('scroll', function() {
    if (frame) return;
    frame = requestAnimationFrame(function() { frame = 0; onScroll(); });
  }, { passive: true });

  window.addEventListener('wheel', function(e) {
    if (!e.ctrlKey) return;
    e.preventDefault();
    setZoom(zoom * (e.deltaY < 0 ? 1.1 : 1 / 1.1));
  }, { passive: false });

  window.addEventListener('keydown', function(e) {
    if (e.ctrlKey || e.metaKey) {
      if (e.key === '+' || e.key === '=') setZoom(zoom * 1.15);
      else if (e.key === '-') setZoom(zoom / 1.15);
      else if (e.key === '0') setZoom(1);
      else return;
      e.preventDefault();
    } else if (!config.word && (e.key === 'ArrowRight' || e.key === 'ArrowLeft')) {
      goTo(current + (e.key === 'ArrowRight' ? 1 : -1));
      e.preventDefault();
    }
  });

  var resizeTimer = 0, width = window.innerWidth;
  window.addEventListener('resize', function() {
    if (window.innerWidth === width) return;
    width = window.innerWidth;
    var keep = position();
    clearTimeout(resizeTimer);
    resizeTimer = setTimeout(function() { relayout(keep); }, 180);
  });

  var position, relayout, goTo, onScroll, showCurrent;

  // ---- PDF ------------------------------------------------------------------
  function startPdf(data) {
    var pdf, ratio = 1.414, pages = [], drawn = {}, token = 0, entries = [];

    pdfjsLib.GlobalWorkerOptions.workerSrc =
      'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js';

    function pageWidth() {
      var room = stage.clientWidth - (window.innerWidth <= 720 ? 16 : 56);
      return Math.floor(Math.max(200, Math.min(room, 860)) * zoom);
    }

    // Only the pages near the screen are drawn, so a long book costs no more
    // memory than a short one.
    function draw(num) {
      var sheet = pages[num - 1].sheet, stamp = token;
      drawn[num] = true;
      pdf.getPage(num).then(function(page) {
        if (stamp !== token || !drawn[num]) return;
        var base = page.getViewport({ scale: 1 });
        var width = pageWidth();
        var viewport = page.getViewport({ scale: width / base.width });
        var sharp = Math.min(window.devicePixelRatio || 1, 2,
          Math.sqrt(16e6 / (viewport.width * viewport.height)));
        var canvas = document.createElement('canvas');
        canvas.width = Math.floor(viewport.width * sharp);
        canvas.height = Math.floor(viewport.height * sharp);
        canvas.style.width = width + 'px';
        canvas.style.height = Math.floor(viewport.height) + 'px';
        sheet.textContent = '';
        sheet.style.height = Math.floor(viewport.height) + 'px';
        sheet.appendChild(canvas);
        return page.render({
          canvasContext: canvas.getContext('2d', { alpha: false }),
          viewport: viewport,
          transform: sharp !== 1 ? [sharp, 0, 0, sharp, 0, 0] : null
        }).promise;
      }).catch(function(e) { delete drawn[num]; fail(e.message); });
    }

    function release(num) {
      var sheet = pages[num - 1].sheet, canvas = sheet.firstChild;
      if (canvas) {
        canvas.width = 0;
        canvas.height = 0;
        sheet.removeChild(canvas);
      }
      delete drawn[num];
    }

    function drawVisible() {
      var top = stage.scrollTop, height = stage.clientHeight || 600;
      pages.forEach(function(p, i) {
        var start = p.sheet.offsetTop, end = start + p.sheet.offsetHeight;
        if (end >= top - height && start <= top + 2 * height) {
          if (!drawn[i + 1]) draw(i + 1);
        } else if (drawn[i + 1] &&
            (end < top - 4 * height || start > top + 5 * height)) {
          release(i + 1);
        }
      });
    }

    function pageAt(y) {
      var low = 0, high = pages.length - 1;
      while (low < high) {
        var mid = (low + high + 1) >> 1;
        if (pages[mid].sheet.offsetTop <= y) low = mid;
        else high = mid - 1;
      }
      return low + 1;
    }

    // Where the reader is, so that zooming keeps the same line in view.
    position = function() {
      if (!pages.length) return null;
      var num = pageAt(stage.scrollTop + 24);
      var sheet = pages[num - 1].sheet;
      return { page: num,
        offset: (stage.scrollTop - sheet.offsetTop) / sheet.offsetHeight };
    };

    relayout = function(keep) {
      if (!pages.length) return;
      token++;
      var width = pageWidth();
      pages.forEach(function(p, i) {
        release(i + 1);
        p.sheet.style.width = width + 'px';
        p.sheet.style.height = Math.floor(width * ratio) + 'px';
      });
      if (keep) {
        var sheet = pages[keep.page - 1].sheet;
        stage.scrollTop = sheet.offsetTop + keep.offset * sheet.offsetHeight;
        stage.scrollLeft = (stage.scrollWidth - stage.clientWidth) / 2;
      }
      drawVisible();
    };

    goTo = function(num) {
      num = Math.min(count, Math.max(1, Math.round(num) || 1));
      stage.scrollTop = pages[num - 1].sheet.offsetTop - (num === 1 ? 24 : 12);
      onScroll();
    };

    showCurrent = function() {
      if (!panel.classList.contains('open')) return;
      var item = thumbs.classList.contains('on')
        ? thumbs.querySelector('.thumb.on') : toc.querySelector('.entry.on');
      if (item) item.scrollIntoView({ block: 'nearest' });
    };

    function mark() {
      var old = thumbs.querySelector('.thumb.on');
      if (old) old.classList.remove('on');
      if (pages[current - 1]) pages[current - 1].thumb.classList.add('on');
      var best = null;
      entries.forEach(function(e) {
        e.node.classList.remove('on');
        if (e.page <= current && (!best || e.page >= best.page)) best = e;
      });
      if (best) best.node.classList.add('on');
      showCurrent();
    }

    onScroll = function() {
      drawVisible();
      var bottom = stage.scrollTop + stage.clientHeight >= stage.scrollHeight - 4;
      var num = bottom ? count : pageAt(stage.scrollTop + stage.clientHeight / 3);
      if (num !== current) {
        current = num;
        mark();
        send({ type: 'page', page: current, pages: count });
      }
    };

    // ---- Thumbnails, drawn one at a time as they come into view
    var queue = Promise.resolve();
    var watcher = new IntersectionObserver(function(found) {
      found.forEach(function(f) {
        if (!f.isIntersecting) return;
        watcher.unobserve(f.target);
        var num = Number(f.target.dataset.page);
        queue = queue.then(function() {
          return pdf.getPage(num).then(function(page) {
            var base = page.getViewport({ scale: 1 });
            var viewport = page.getViewport({ scale: 200 / base.width });
            var canvas = document.createElement('canvas');
            canvas.width = viewport.width;
            canvas.height = viewport.height;
            var sheet = f.target.querySelector('.sheet');
            sheet.style.height = (128 * base.height / base.width) + 'px';
            sheet.appendChild(canvas);
            return page.render({
              canvasContext: canvas.getContext('2d', { alpha: false }),
              viewport: viewport
            }).promise;
          });
        }).catch(function() {});
      });
    }, { root: thumbs, rootMargin: '300px' });

    function outline(items, level) {
      return items.reduce(function(done, item) {
        return done.then(function() {
          if (entries.length >= 600) return;
          var dest = typeof item.dest === 'string'
            ? pdf.getDestination(item.dest) : Promise.resolve(item.dest);
          return dest.then(function(d) {
            return d ? pdf.getPageIndex(d[0]) : null;
          }).catch(function() { return null; }).then(function(index) {
            if (index !== null) {
              var num = index + 1;
              var node = addEntry(item.title, level, num,
                function() { goTo(num); });
              entries.push({ node: node, page: num });
            }
            if (level < 2 && item.items) return outline(item.items, level + 1);
          });
        });
      }, Promise.resolve());
    }

    pdfjsLib.getDocument({ data: data }).promise.then(function(document_) {
      pdf = document_;
      count = pdf.numPages;
      return pdf.getPage(1);
    }).then(function(first) {
      var size = first.getViewport({ scale: 1 });
      ratio = size.height / size.width;
      var width = pageWidth();
      for (var n = 1; n <= count; n++) {
        var sheet = document.createElement('div');
        sheet.className = 'page';
        sheet.style.width = width + 'px';
        sheet.style.height = Math.floor(width * ratio) + 'px';
        var folio = document.createElement('div');
        folio.className = 'folio';
        folio.textContent = n;
        stage.appendChild(sheet);
        stage.appendChild(folio);

        var thumb = document.createElement('button');
        thumb.type = 'button';
        thumb.className = 'thumb';
        thumb.dataset.page = n;
        var small = document.createElement('span');
        small.className = 'sheet';
        small.style.height = (128 * ratio) + 'px';
        var number = document.createElement('span');
        number.className = 'num';
        number.textContent = n;
        thumb.appendChild(small);
        thumb.appendChild(number);
        thumb.onclick = (function(num) {
          return function() {
            goTo(num);
            if (window.innerWidth <= 720) setPanel(false);
          };
        })(n);
        thumbs.appendChild(thumb);
        watcher.observe(thumb);
        pages.push({ sheet: sheet, thumb: thumb });
      }
      hasPanel = true;
      current = Math.min(count, Math.max(1, config.startPage));
      return pdf.getOutline().catch(function() { return null; });
    }).then(function(items) {
      var listed = items && items.length;
      byId('tabs').style.display = listed ? 'flex' : 'none';
      if (!listed) thumbs.style.paddingTop = '14px';
      return (listed ? outline(items, 0) : Promise.resolve()).then(function() {
        var start = current;
        ready(entries.length ? 'contents' : 'pages');
        goTo(start);
        current = start;
        mark();
        send({ type: 'page', page: current, pages: count });
        drawVisible();
      });
    }).catch(function(e) { fail(e.message); });
  }

  // ---- Word -----------------------------------------------------------------
  function startWord(data) {
    var headings = [];

    function screens() {
      return Math.max(1, Math.ceil(stage.scrollHeight / stage.clientHeight));
    }
    function share() {
      var room = stage.scrollHeight - stage.clientHeight;
      return room <= 0 ? 1 : Math.min(1, stage.scrollTop / room);
    }
    function report() {
      var pages = screens();
      current = Math.min(pages, 1 + Math.round(share() * (pages - 1)));
      send({ type: 'page', page: current, pages: pages, share: share() });
    }

    position = function() { return share(); };
    relayout = function(keep) {
      paper.style.zoom = zoom;
      if (keep !== null) {
        stage.scrollTop = keep * (stage.scrollHeight - stage.clientHeight);
        stage.scrollLeft = (stage.scrollWidth - stage.clientWidth) / 2;
      }
    };
    goTo = function(num) {
      var pages = screens();
      num = Math.min(pages, Math.max(1, num));
      stage.scrollTop = pages === 1 ? 0
        : (num - 1) / (pages - 1) * (stage.scrollHeight - stage.clientHeight);
    };
    showCurrent = function() {
      var item = toc.querySelector('.entry.on');
      if (item && panel.classList.contains('open')) {
        item.scrollIntoView({ block: 'nearest' });
      }
    };
    onScroll = function() {
      var best = null;
      headings.forEach(function(h) {
        h.node.classList.remove('on');
        if (h.target.getBoundingClientRect().top < stage.clientHeight / 3) best = h;
      });
      if (best) best.node.classList.add('on');
      showCurrent();
      report();
    };

    mammoth.convertToHtml({ arrayBuffer: data }).then(function(result) {
      paper.innerHTML = result.value;
      // The document was uploaded by someone: only web and mail links survive.
      paper.querySelectorAll('a[href]').forEach(function(a) {
        var href = a.getAttribute('href');
        if (/^(https?:|mailto:)/i.test(href)) {
          a.target = '_blank';
          a.rel = 'noopener noreferrer';
          return;
        }
        a.removeAttribute('href');
        if (href.charAt(0) === '#') {
          a.style.cursor = 'pointer';
          a.onclick = function() {
            var target = document.getElementById(href.slice(1));
            if (target) target.scrollIntoView();
          };
        }
      });
      paper.style.display = 'block';
      paper.querySelectorAll('h1, h2, h3').forEach(function(target) {
        var title = target.textContent.trim();
        if (!title) return;
        var node = addEntry(title, Number(target.tagName.charAt(1)) - 1, null,
          function() { target.scrollIntoView({ block: 'start' }); });
        headings.push({ node: node, target: target });
      });
      hasPanel = headings.length > 1;
      byId('tabs').style.display = 'none';
      toc.style.paddingTop = '14px';
      ready('contents');
      setTimeout(function() {
        goTo(config.startPage);
        report();
      }, 60);
    }).catch(function(e) { fail(e.message); });
  }

  if (typeof ${word ? 'mammoth' : 'pdfjsLib'} === 'undefined') {
    fail('');
  } else {
    fileBytes.then(config.word ? startWord : startPdf);
    send({ type: 'ready' });
  }
})();
</script>
</body>
</html>
''';
}
