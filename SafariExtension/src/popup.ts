document.getElementById('open-settings')?.addEventListener('click', () => {
  window.location.href = 'clearflow://settings';
});
document.getElementById('open-safari')?.addEventListener('click', () => {
  window.location.href = 'clearflow://enable';
});

browser.runtime.sendMessage({ type: 'getState' }, (response) => {
  void browser.runtime.lastError;
  const settings = response?.settings;
  const stats = response?.stats;
  const status = document.getElementById('status');
  const mode = document.getElementById('mode');
  if (!settings) {
    if (status) status.textContent = '请打开净流 ClearFlow App 完成初始化';
    if (mode) mode.textContent = '如果已打开 App，请在 Safari 设置中允许扩展访问 X。';
    return;
  }
  if (status) {
    status.textContent = settings.enabled ? '净空引擎已开启' : '净空引擎已暂停';
    status.style.color = settings.enabled ? '#18734a' : '#8a5b19';
  }
  const preset = settings.preset === 'light' ? '轻度' : settings.preset === 'strict' ? '极致' : '标准';
  if (mode) mode.textContent = `${preset}策略 · ${settings.interceptionMode === 'strip' ? '无痕隐藏' : '折叠条'} · 本地处理`;
  const todayKey = (() => {
    const date = new Date();
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    return `${year}-${month}-${day}`;
  })();
  const today = document.getElementById('today');
  const total = document.getElementById('total');
  if (today) today.textContent = String(stats?.byDay?.[todayKey] ?? 0);
  if (total) total.textContent = String(stats?.totalBlocked ?? 0);
});
