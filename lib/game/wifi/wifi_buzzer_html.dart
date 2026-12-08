const String wifiBuzzerHtmlPage = r'''<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<title>MeloDuel — Кнопка</title>
<style>
  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; user-select: none; }
  html, body {
    margin: 0; padding: 0; width: 100%; height: 100%;
    background: #0F1420; color: #F8FAFC;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    overflow: hidden;
  }
  .wrap { display: flex; flex-direction: column; height: 100%; padding: 14px; gap: 12px; }
  .top {
    display: flex; align-items: center; justify-content: space-between;
    background: #1A2233; border: 1px solid #2A354D; border-radius: 14px;
    padding: 10px 14px; font-size: 13px;
  }
  .dot { display: inline-block; width: 9px; height: 9px; border-radius: 50%; margin-right: 6px; background: #64748B; }
  .dot.ok { background: #22C55E; }
  .score { font-weight: 800; font-size: 15px; }
  .center { flex: 1; display: flex; flex-direction: column; justify-content: center; gap: 12px; min-height: 0; }
  .team-grid { display: flex; flex-direction: column; gap: 14px; flex: 1; }
  .team-btn {
    flex: 1; border: none; border-radius: 22px; color: #fff; font-size: 22px; font-weight: 900;
    display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 6px;
    cursor: pointer; transition: transform .08s;
  }
  .team-btn:active { transform: scale(0.97); }
  .team-red { background: linear-gradient(135deg, #FF4D67, #C81E45); box-shadow: 0 10px 28px rgba(255,77,103,.35); }
  .team-blue { background: linear-gradient(135deg, #38BDF8, #1D4ED8); box-shadow: 0 10px 28px rgba(56,189,248,.35); }
  .sub { font-size: 13px; font-weight: 600; opacity: .88; }
  .buzz-btn {
    flex: 1; width: 100%; border: 2px solid rgba(255,255,255,.18); border-radius: 28px;
    color: #fff; font-size: 40px; font-weight: 900; letter-spacing: 1px;
    display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 8px;
    cursor: pointer; touch-action: manipulation;
  }
  .buzz-btn:active { transform: scale(0.96); }
  .buzz-muted { background: #1E293B !important; box-shadow: none !important; opacity: .75; }
  .card {
    flex: 1; background: #1A2233; border: 1px solid #2A354D; border-radius: 22px;
    display: flex; flex-direction: column; align-items: center; justify-content: center;
    padding: 20px; text-align: center; gap: 8px;
  }
  .opts { display: flex; flex-direction: column; gap: 9px; flex: 1; justify-content: center; }
  .opt-btn {
    width: 100%; text-align: left; padding: 13px 14px; border-radius: 14px;
    background: #1A2233; border: 1px solid #334155; color: #F8FAFC;
    display: flex; align-items: center; gap: 11px; cursor: pointer;
  }
  .opt-btn:active { background: #26334D; transform: scale(0.98); }
  .badge {
    width: 28px; height: 28px; border-radius: 8px; background: rgba(255,255,255,.12);
    display: flex; align-items: center; justify-content: center; font-weight: 800; flex-shrink: 0;
  }
  .opt-t { font-weight: 700; font-size: 15px; line-height: 1.2; }
  .opt-a { font-size: 12px; color: #94A3B8; margin-top: 2px; }
  .bar-bg { height: 7px; border-radius: 6px; background: #2A354D; overflow: hidden; }
  .bar-fg { height: 100%; background: #38BDF8; transition: width .1s linear; }
  .switch-link {
    background: transparent; border: 1px solid #334155; color: #94A3B8;
    border-radius: 10px; padding: 6px 10px; font-size: 12px; cursor: pointer;
  }
</style>
</head>
<body>
<div class="wrap">
  <div class="top">
    <div><span id="dot" class="dot"></span><span id="conn">Подключение...</span></div>
    <div id="scoreboard" class="score">0 : 0</div>
    <button id="changeTeam" class="switch-link" style="display:none" onclick="releaseTeam()">Сменить</button>
  </div>
  <div id="view" class="center"></div>
</div>
<script>
let ws = null;
let myTeam = sessionStorage.getItem('mm_team') || '';
let state = {
  phase: 'lobby', p1Name: 'Игрок 1', p2Name: 'Игрок 2',
  p1Score: 0, p2Score: 0, p1Connected: false, p2Connected: false,
  countdown: 3, activeResponder: '', options: [], answerStyle: 'fourOptions',
  answerProgress: 1, p1Locked: false, p2Locked: false,
  p1FreezeMs: 0, p2FreezeMs: 0, revealTitle: '', revealArtist: '', outcome: ''
};

function connect() {
  const proto = location.protocol === 'https:' ? 'wss' : 'ws';
  ws = new WebSocket(proto + '://' + location.host + '/ws');
  ws.onopen = () => {
    document.getElementById('dot').className = 'dot ok';
    document.getElementById('conn').textContent = 'Онлайн';
    if (myTeam) send({ type: 'join', team: myTeam });
    render();
  };
  ws.onmessage = (ev) => {
    try {
      const msg = JSON.parse(ev.data);
      if (msg.type === 'state') { state = Object.assign(state, msg); render(); }
    } catch (_) {}
  };
  ws.onclose = () => {
    document.getElementById('dot').className = 'dot';
    document.getElementById('conn').textContent = 'Переподключение...';
    setTimeout(connect, 1200);
  };
}

function send(obj) {
  if (ws && ws.readyState === 1) ws.send(JSON.stringify(obj));
}

function joinTeam(team) {
  myTeam = team;
  sessionStorage.setItem('mm_team', team);
  send({ type: 'join', team });
  vibe(35);
  render();
}

function releaseTeam() {
  myTeam = '';
  sessionStorage.removeItem('mm_team');
  send({ type: 'leave' });
  render();
}

function doBuzz() {
  if (!myTeam) return;
  vibe(50);
  send({ type: 'buzz', team: myTeam });
}

function pickOption(idx) {
  vibe(30);
  send({ type: 'answer', team: myTeam, index: idx });
}

function vibe(ms) {
  if (navigator.vibrate) try { navigator.vibrate(ms); } catch (_) {}
}

function esc(s) {
  return String(s || '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
}

function render() {
  const sb = document.getElementById('scoreboard');
  sb.textContent = state.p1Score + ' : ' + state.p2Score;
  const chBtn = document.getElementById('changeTeam');
  chBtn.style.display = myTeam ? 'inline-block' : 'none';
  const view = document.getElementById('view');

  if (!myTeam) {
    view.innerHTML =
      '<div class="team-grid">' +
        '<button class="team-btn team-red" onclick="joinTeam(\'p1\')">' +
          '<div>' + esc(state.p1Name) + '</div>' +
          '<div class="sub">' + (state.p1Connected ? '● Подключён телефон' : 'Нажми, чтобы занять Красную кнопку') + '</div>' +
        '</button>' +
        '<button class="team-btn team-blue" onclick="joinTeam(\'p2\')">' +
          '<div>' + esc(state.p2Name) + '</div>' +
          '<div class="sub">' + (state.p2Connected ? '● Подключён телефон' : 'Нажми, чтобы занять Синюю кнопку') + '</div>' +
        '</button>' +
      '</div>';
    return;
  }

  const isRed = myTeam === 'p1';
  const myName = isRed ? state.p1Name : state.p2Name;
  const teamCls = isRed ? 'team-red' : 'team-blue';
  const locked = isRed ? state.p1Locked : state.p2Locked;
  const freezeMs = isRed ? state.p1FreezeMs : state.p2FreezeMs;
  const ph = state.phase;

  if (ph === 'lobby' || ph === 'loadingPool' || ph === 'loadingTrack') {
    view.innerHTML =
      '<div class="card">' +
        '<div style="font-size:24px;font-weight:900;color:' + (isRed ? '#FF5E73' : '#38BDF8') + '">' + esc(myName) + '</div>' +
        '<div style="font-size:15px;color:#CBD5E1">Кнопка готова! Ждём старт на главном экране...</div>' +
      '</div>';
    return;
  }

  if (ph === 'finished') {
    view.innerHTML =
      '<div class="card">' +
        '<div style="font-size:26px;font-weight:900">Матч завершён!</div>' +
        '<div style="font-size:20px;font-weight:800;margin-top:6px">' + esc(state.p1Name) + ' ' + state.p1Score + ' : ' + state.p2Score + ' ' + esc(state.p2Name) + '</div>' +
        '<div class="sub">Оставайся здесь для реванша</div>' +
      '</div>';
    return;
  }

  if (ph === 'revealed') {
    view.innerHTML =
      '<div class="card">' +
        '<div style="font-size:15px;font-weight:800;color:#38BDF8">' + esc(state.outcome || 'Итог раунда') + '</div>' +
        '<div style="font-size:22px;font-weight:900;margin-top:6px">' + esc(state.revealTitle) + '</div>' +
        '<div style="font-size:15px;color:#94A3B8">' + esc(state.revealArtist) + '</div>' +
      '</div>';
    return;
  }

  if (ph === 'answering' && state.activeResponder === myTeam) {
    const pct = Math.max(0, Math.min(100, Math.round((state.answerProgress || 0) * 100)));
    const letters = ['A', 'B', 'C', 'D'];
    let optsHtml = '<div class="bar-bg"><div class="bar-fg" style="width:' + pct + '%;background:' + (isRed ? '#FF5E73' : '#38BDF8') + '"></div></div><div class="opts">';
    (state.options || []).forEach((o, i) => {
      const main = state.answerStyle === 'artistOnly' ? o.artist : o.title;
      const sub = state.answerStyle === 'artistOnly' ? '' : '<div class="opt-a">' + esc(o.artist) + '</div>';
      optsHtml += '<button class="opt-btn" onclick="pickOption(' + i + ')"><div class="badge">' + (letters[i] || i+1) + '</div><div><div class="opt-t">' + esc(main) + '</div>' + sub + '</div></button>';
    });
    optsHtml += '</div>';
    view.innerHTML = optsHtml;
    return;
  }

  if (ph === 'verbalCheck' && state.activeResponder === myTeam) {
    view.innerHTML =
      '<div class="card" style="border-color:' + (isRed ? '#FF5E73' : '#38BDF8') + '">' +
        '<div style="font-size:28px;font-weight:900;color:' + (isRed ? '#FF5E73' : '#38BDF8') + '">ТВОЙ ХОД!</div>' +
        '<div style="font-size:17px">Называй трек вслух ведущему!</div>' +
      '</div>';
    return;
  }

  if ((ph === 'answering' || ph === 'verbalCheck') && state.activeResponder !== myTeam) {
    view.innerHTML =
      '<div class="card">' +
        '<div style="font-size:20px;font-weight:800">Отвечает соперник...</div>' +
        '<div class="sub">Если ошибётся — жми на перехват!</div>' +
      '</div>';
    return;
  }

  if (locked) {
    view.innerHTML =
      '<div class="card" style="border-color:#EF4444">' +
        '<div style="font-size:22px;font-weight:900;color:#EF4444">Промах</div>' +
        '<div class="sub">Ход перешёл сопернику</div>' +
      '</div>';
    return;
  }

  if (freezeMs > 0) {
    view.innerHTML =
      '<div class="card" style="border-color:#F59E0B">' +
        '<div style="font-size:24px;font-weight:900;color:#F59E0B">ФАЛЬСТАРТ!</div>' +
        '<div class="sub">Заморозка ' + (freezeMs / 1000).toFixed(1) + ' сек</div>' +
      '</div>';
    return;
  }

  const isCd = ph === 'countdown';
  view.innerHTML =
    '<button class="buzz-btn ' + (isCd ? 'buzz-muted' : teamCls) + '" onpointerdown="doBuzz()">' +
      '<div>' + (isCd ? state.countdown : 'ЗНАЮ!') + '</div>' +
      '<div class="sub">' + (isCd ? 'Жди старта — не жми раньше!' : esc(myName)) + '</div>' +
    '</button>';
}

connect();
</script>
</body>
</html>
''';
