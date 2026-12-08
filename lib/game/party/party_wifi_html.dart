const String partyWifiHtmlPage = r'''<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<title>MeloMania Party</title>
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
    padding: 9px 13px; font-size: 13px; gap: 8px;
  }
  .dot { display: inline-block; width: 9px; height: 9px; border-radius: 50%; margin-right: 6px; background: #64748B; }
  .dot.ok { background: #22C55E; }
  .score-pill { font-weight: 900; font-size: 14px; color: #38BDF8; white-space: nowrap; }
  .center { flex: 1; display: flex; flex-direction: column; justify-content: center; gap: 12px; min-height: 0; overflow-y: auto; }
  .card {
    background: #1A2233; border: 1px solid #2A354D; border-radius: 20px;
    padding: 18px; display: flex; flex-direction: column; gap: 12px;
  }
  .card-center { flex: 1; align-items: center; justify-content: center; text-align: center; }
  input[type=text] {
    width: 100%; padding: 13px 14px; border-radius: 12px; border: 1px solid #334155;
    background: #0F1420; color: #fff; font-size: 16px; font-weight: 700; outline: none;
    user-select: text;
  }
  .row-wrap { display: flex; flex-wrap: wrap; gap: 8px; justify-content: center; }
  .color-dot {
    width: 38px; height: 38px; border-radius: 50%; border: 3px solid transparent; cursor: pointer;
  }
  .color-dot.sel { border-color: #fff; transform: scale(1.12); }
  .emoji-btn {
    width: 42px; height: 42px; border-radius: 12px; border: 1px solid #334155;
    background: #0F1420; font-size: 22px; cursor: pointer;
    display: flex; align-items: center; justify-content: center;
  }
  .emoji-btn.sel { border-color: #38BDF8; background: rgba(56,189,248,.22); }
  .join-btn {
    width: 100%; padding: 15px; border: none; border-radius: 16px;
    font-size: 17px; font-weight: 900; color: #0F1420; cursor: pointer;
  }
  .buzz-btn {
    flex: 1; width: 100%; border: 2px solid rgba(255,255,255,.2); border-radius: 28px;
    color: #fff; font-size: 42px; font-weight: 900; letter-spacing: 1px;
    display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 8px;
    cursor: pointer; touch-action: manipulation;
  }
  .buzz-btn:active { transform: scale(0.96); }
  .buzz-muted { background: #1E293B !important; box-shadow: none !important; opacity: .78; }
  .sub { font-size: 13px; font-weight: 600; opacity: .88; }
  .bar-bg { height: 8px; border-radius: 6px; background: #2A354D; overflow: hidden; flex-shrink: 0; }
  .bar-fg { height: 100%; transition: width .1s linear; }
  .opts { display: flex; flex-direction: column; gap: 9px; flex: 1; justify-content: center; }
  .opt-btn {
    width: 100%; text-align: left; padding: 13px 14px; border-radius: 15px;
    background: #1A2233; border: 2px solid #334155; color: #F8FAFC;
    display: flex; align-items: center; gap: 11px; cursor: pointer;
  }
  .opt-btn:active { transform: scale(0.98); }
  .badge {
    width: 32px; height: 32px; border-radius: 9px; color: #fff;
    display: flex; align-items: center; justify-content: center; font-weight: 900; flex-shrink: 0;
  }
  .opt-t { font-weight: 700; font-size: 15px; line-height: 1.22; }
  .opt-a { font-size: 12px; color: #94A3B8; margin-top: 2px; }
  .switch-link {
    background: transparent; border: 1px solid #334155; color: #94A3B8;
    border-radius: 9px; padding: 5px 9px; font-size: 11.5px; cursor: pointer;
  }
  .err { color: #F87171; font-size: 13px; font-weight: 700; text-align: center; }
</style>
</head>
<body>
<div class="wrap">
  <div class="top">
    <div><span id="dot" class="dot"></span><span id="conn">Подключение...</span></div>
    <div id="myScore" class="score-pill"></div>
    <button id="leaveBtn" class="switch-link" style="display:none" onclick="leaveGame()">Выйти</button>
  </div>
  <div id="view" class="center"></div>
</div>
<script>
const COLORS = ['#FF5E73','#38BDF8','#22C55E','#FFB800','#A855F7','#F97316'];
const EMOJIS = ['🔥','⚡','🎸','🎧','🦊','🚀','👑','💎'];
const OPT_COLORS = ['#E11D48','#2563EB','#D97706','#16A34A'];

let ws = null;
let myId = sessionStorage.getItem('mm_pid') || ('t_' + Math.random().toString(36).slice(2, 9));
sessionStorage.setItem('mm_pid', myId);
let joined = sessionStorage.getItem('mm_joined') === '1';
let draftName = sessionStorage.getItem('mm_name') || '';
let draftColor = sessionStorage.getItem('mm_color') || COLORS[Math.floor(Math.random() * COLORS.length)];
let draftEmoji = sessionStorage.getItem('mm_emoji') || EMOJIS[Math.floor(Math.random() * EMOJIS.length)];
let joinError = '';
let lastRenderKey = '';

let state = {
  mode: 'buzzers', phase: 'lobby', countdown: 3, activeResponder: '',
  options: [], answerStyle: 'fourOptions', progress: 1,
  revealTitle: '', revealArtist: '', outcome: '', teams: []
};

function connect() {
  const proto = location.protocol === 'https:' ? 'wss' : 'ws';
  ws = new WebSocket(proto + '://' + location.host + '/ws');
  ws.onopen = () => {
    document.getElementById('dot').className = 'dot ok';
    document.getElementById('conn').textContent = 'Онлайн';
    if (joined) sendJoin();
    render(true);
  };
  ws.onmessage = (ev) => {
    try {
      const msg = JSON.parse(ev.data);
      if (msg.type === 'state') {
        state = Object.assign(state, msg);
        if (joined && !findMe() && state.phase === 'lobby') {
          // Возможно ведущий удалил команду
        }
        render(false);
      } else if (msg.type === 'error') {
        joinError = msg.message || 'Ошибка подключения';
        joined = false;
        sessionStorage.removeItem('mm_joined');
        render(true);
      } else if (msg.type === 'kicked') {
        joined = false;
        sessionStorage.removeItem('mm_joined');
        joinError = 'Ведущий отключил команду';
        render(true);
      }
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

function sendJoin() {
  const name = (draftName || '').trim() || ('Команда ' + draftEmoji);
  draftName = name;
  sessionStorage.setItem('mm_name', name);
  sessionStorage.setItem('mm_color', draftColor);
  sessionStorage.setItem('mm_emoji', draftEmoji);
  sessionStorage.setItem('mm_joined', '1');
  joined = true;
  joinError = '';
  send({ type: 'join', id: myId, name: name, color: draftColor, emoji: draftEmoji });
}

function submitJoin() {
  const inp = document.getElementById('nameInput');
  if (inp) draftName = inp.value;
  vibe(35);
  sendJoin();
  render(true);
}

function leaveGame() {
  joined = false;
  sessionStorage.removeItem('mm_joined');
  send({ type: 'leave', id: myId });
  render(true);
}

function pickColor(c) { draftColor = c; render(true); }
function pickEmoji(e) { draftEmoji = e; render(true); }
function doBuzz() { vibe(50); send({ type: 'buzz', id: myId }); }
function pickOption(idx) { vibe(30); send({ type: 'answer', id: myId, index: idx }); }
function vibe(ms) { if (navigator.vibrate) try { navigator.vibrate(ms); } catch (_) {} }
function esc(s) {
  return String(s || '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
}

function findMe() {
  return (state.teams || []).find(t => t.id === myId) || null;
}

function myRank() {
  const sorted = [...(state.teams || [])].sort((a, b) => b.score - a.score);
  const idx = sorted.findIndex(t => t.id === myId);
  return idx >= 0 ? (idx + 1) : 0;
}

function render(force) {
  const me = findMe();
  const scoreEl = document.getElementById('myScore');
  const leaveBtn = document.getElementById('leaveBtn');
  leaveBtn.style.display = joined ? 'inline-block' : 'none';

  if (joined && me) {
    const r = myRank();
    scoreEl.textContent = me.emoji + ' ' + me.score + (r > 0 ? ' (#' + r + ')' : '');
    scoreEl.style.color = me.color;
  } else {
    scoreEl.textContent = state.mode === 'arena' ? 'Квиз-арена' : 'Кнопки Wi-Fi';
    scoreEl.style.color = '#38BDF8';
  }

  // Если мы на экране ввода имени, не перерисовываем без force чтобы не сбить фокус клавиатуры
  if (!joined) {
    if (!force && lastRenderKey === 'join') return;
    lastRenderKey = 'join';
    const view = document.getElementById('view');
    const cHtml = COLORS.map(c =>
      '<button class="color-dot ' + (draftColor === c ? 'sel' : '') + '" style="background:' + c + '" onclick="pickColor(\'' + c + '\')"></button>'
    ).join('');
    const eHtml = EMOJIS.map(e =>
      '<button class="emoji-btn ' + (draftEmoji === e ? 'sel' : '') + '" onclick="pickEmoji(\'' + e + '\')">' + e + '</button>'
    ).join('');
    view.innerHTML =
      '<div class="card">' +
        '<div style="font-size:18px;font-weight:900;text-align:center">' +
          (state.mode === 'arena' ? 'Квиз-арена • Вход' : 'MeloDuel • Вход команды') +
        '</div>' +
        '<input id="nameInput" type="text" maxlength="18" placeholder="Название команды..." value="' + esc(draftName) + '" oninput="draftName=this.value">' +
        '<div class="row-wrap">' + cHtml + '</div>' +
        '<div class="row-wrap">' + eHtml + '</div>' +
        (joinError ? '<div class="err">' + esc(joinError) + '</div>' : '') +
        '<button class="join-btn" style="background:' + draftColor + '" onclick="submitJoin()">' +
          draftEmoji + ' ВОЙТИ В ИГРУ' +
        '</button>' +
      '</div>';
    return;
  }

  lastRenderKey = 'game';
  const view = document.getElementById('view');
  const myColor = me ? me.color : draftColor;
  const myName = me ? me.name : draftName;
  const myEmoji = me ? me.emoji : draftEmoji;
  const ph = state.phase;

  if (ph === 'lobby' || ph === 'loadingPool' || ph === 'loadingTrack') {
    view.innerHTML =
      '<div class="card card-center" style="border-color:' + myColor + '">' +
        '<div style="font-size:48px">' + myEmoji + '</div>' +
        '<div style="font-size:24px;font-weight:900;color:' + myColor + '">' + esc(myName) + '</div>' +
        '<div class="sub">Ты в игре! Ждём старт на главном экране...</div>' +
      '</div>';
    return;
  }

  if (ph === 'finished') {
    const r = myRank();
    view.innerHTML =
      '<div class="card card-center" style="border-color:' + myColor + '">' +
        '<div style="font-size:48px">' + (r === 1 ? '🏆' : myEmoji) + '</div>' +
        '<div style="font-size:24px;font-weight:900">' + (r > 0 ? r + ' место!' : 'Финиш!') + '</div>' +
        '<div style="font-size:20px;font-weight:800;color:' + myColor + '">' + (me ? me.score : 0) + ' очков</div>' +
        '<div class="sub">Оставайся здесь для реванша</div>' +
      '</div>';
    return;
  }

  if (ph === 'revealed') {
    const deltaText = me && me.roundDelta > 0
      ? ('+' + me.roundDelta + ' очков!')
      : (state.mode === 'arena' && me && me.answered ? 'Мимо' : (state.outcome || 'Итог раунда'));
    const deltaColor = me && me.roundDelta > 0 ? '#22C55E' : '#38BDF8';
    view.innerHTML =
      '<div class="card card-center">' +
        '<div style="font-size:18px;font-weight:900;color:' + deltaColor + '">' + esc(deltaText) + '</div>' +
        '<div style="font-size:21px;font-weight:900;margin-top:4px">' + esc(state.revealTitle) + '</div>' +
        '<div style="font-size:14px;color:#94A3B8">' + esc(state.revealArtist) + '</div>' +
      '</div>';
    return;
  }

  // === РЕЖИМ КВИЗ-АРЕНА (KAHOOT) ===
  if (state.mode === 'arena') {
    if (ph === 'countdown') {
      view.innerHTML =
        '<div class="card card-center">' +
          '<div style="font-size:64px;font-weight:900;color:#FFB800">' + state.countdown + '</div>' +
          '<div class="sub">Приготовься отвечать!</div>' +
        '</div>';
      return;
    }
    if (me && me.answered) {
      view.innerHTML =
        '<div class="card card-center" style="border-color:' + myColor + '">' +
          '<div style="font-size:44px">✅</div>' +
          '<div style="font-size:22px;font-weight:900">Ответ принят!</div>' +
          '<div class="sub">Ждём остальные команды...</div>' +
        '</div>';
      return;
    }
    const pct = Math.max(0, Math.min(100, Math.round((state.progress || 0) * 100)));
    const letters = ['A', 'B', 'C', 'D'];
    let html = '<div class="bar-bg"><div class="bar-fg" style="width:' + pct + '%;background:' + myColor + '"></div></div><div class="opts">';
    (state.options || []).forEach((o, i) => {
      const main = state.answerStyle === 'artistOnly' ? o.artist : o.title;
      const sub = state.answerStyle === 'artistOnly' ? '' : '<div class="opt-a">' + esc(o.artist) + '</div>';
      const oc = OPT_COLORS[i % OPT_COLORS.length];
      html += '<button class="opt-btn" style="border-color:' + oc + '" onclick="pickOption(' + i + ')">' +
        '<div class="badge" style="background:' + oc + '">' + (letters[i] || i+1) + '</div>' +
        '<div><div class="opt-t">' + esc(main) + '</div>' + sub + '</div></button>';
    });
    html += '</div>';
    view.innerHTML = html;
    return;
  }

  // === РЕЖИМ КНОПКИ ПО WI-FI (2–6 КОМАНД) ===
  if (ph === 'answering' && state.activeResponder === myId) {
    const pct = Math.max(0, Math.min(100, Math.round((state.progress || 0) * 100)));
    const letters = ['A', 'B', 'C', 'D'];
    let html = '<div class="bar-bg"><div class="bar-fg" style="width:' + pct + '%;background:' + myColor + '"></div></div><div class="opts">';
    (state.options || []).forEach((o, i) => {
      const main = state.answerStyle === 'artistOnly' ? o.artist : o.title;
      const sub = state.answerStyle === 'artistOnly' ? '' : '<div class="opt-a">' + esc(o.artist) + '</div>';
      html += '<button class="opt-btn" onclick="pickOption(' + i + ')"><div class="badge" style="background:' + myColor + '">' + (letters[i] || i+1) + '</div><div><div class="opt-t">' + esc(main) + '</div>' + sub + '</div></button>';
    });
    html += '</div>';
    view.innerHTML = html;
    return;
  }

  if (ph === 'verbalCheck' && state.activeResponder === myId) {
    view.innerHTML =
      '<div class="card card-center" style="border-color:' + myColor + '">' +
        '<div style="font-size:28px;font-weight:900;color:' + myColor + '">ТВОЙ ХОД!</div>' +
        '<div style="font-size:17px">Называй трек вслух ведущему!</div>' +
      '</div>';
    return;
  }

  if ((ph === 'answering' || ph === 'verbalCheck') && state.activeResponder !== myId) {
    const resp = (state.teams || []).find(t => t.id === state.activeResponder);
    view.innerHTML =
      '<div class="card card-center">' +
        '<div style="font-size:20px;font-weight:800">Отвечает ' + esc(resp ? (resp.emoji + ' ' + resp.name) : 'соперник') + '...</div>' +
        '<div class="sub">Если ошибётся — жми на перехват!</div>' +
      '</div>';
    return;
  }

  if (me && me.locked) {
    view.innerHTML =
      '<div class="card card-center" style="border-color:#EF4444">' +
        '<div style="font-size:22px;font-weight:900;color:#EF4444">Промах</div>' +
        '<div class="sub">Ход перешёл другим командам</div>' +
      '</div>';
    return;
  }

  if (me && me.freezeMs > 0) {
    view.innerHTML =
      '<div class="card card-center" style="border-color:#F59E0B">' +
        '<div style="font-size:24px;font-weight:900;color:#F59E0B">ФАЛЬСТАРТ!</div>' +
        '<div class="sub">Заморозка ' + (me.freezeMs / 1000).toFixed(1) + ' сек</div>' +
      '</div>';
    return;
  }

  const isCd = ph === 'countdown';
  view.innerHTML =
    '<button class="buzz-btn ' + (isCd ? 'buzz-muted' : '') + '" style="' +
      (isCd ? '' : 'background:linear-gradient(135deg,' + myColor + ',' + myColor + 'AA);box-shadow:0 12px 32px ' + myColor + '55;') +
      '" onpointerdown="doBuzz()">' +
      '<div>' + (isCd ? state.countdown : 'ЗНАЮ!') + '</div>' +
      '<div class="sub">' + (isCd ? 'Жди старта — не жми раньше!' : (myEmoji + ' ' + esc(myName))) + '</div>' +
    '</button>';
}

connect();
</script>
</body>
</html>
''';
