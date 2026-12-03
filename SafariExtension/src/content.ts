import {
  SlidingWindowTracker,
  ThreadDuplicateTracker,
  evaluateTweet,
  type ExtractedAuthor,
  type ExtractedTweet,
  type InterceptionDecision,
} from './shared/upstream/index';
import {
  createEngineConfig,
  defaultIOSSettings,
  emptySnapshot,
  normalizeIOSSettings,
  type IOSSettings,
  type KnownAuthors,
} from './shared/config';

(() => {
  const pageScript = document.createElement('script');
  pageScript.src = browser.runtime.getURL('page.js');
  pageScript.async = false;
  (document.head || document.documentElement).appendChild(pageScript);
  pageScript.remove();

  const style = document.createElement('style');
  style.textContent = '[data-kxc-ios-hidden="true"]{display:none!important}article[data-kxc-ios-expanded="true"]{background:rgba(23,115,74,.07)!important;box-shadow:inset 3px 0 0 #3a8d65!important}';
  document.documentElement.appendChild(style);

  let settings = defaultIOSSettings();
  const authors: KnownAuthors = new Map();
  const tweets = new Map<string, ExtractedTweet>();
  const decisions = new Map<string, InterceptionDecision>();
  const snapshot = emptySnapshot();
  let config = createEngineConfig(settings, authors);
  let viewer: string | undefined;
  let windowTracker = new SlidingWindowTracker();
  let duplicateTracker = new ThreadDuplicateTracker();
  let scanFrame = 0;

  interface ArticleRecord {
    tweetId: string;
    cell: HTMLElement;
    host?: HTMLElement;
    expanded: boolean;
  }
  const articles = new Map<HTMLElement, ArticleRecord>();

  function sendNative(message: Record<string, unknown>): Promise<any> {
    return new Promise((resolve) => {
      try {
        browser.runtime.sendMessage(message, (response) => {
          void browser.runtime.lastError;
          resolve(response);
        });
      } catch {
        resolve(undefined);
      }
    });
  }

  function recompute() {
    config = createEngineConfig(settings, authors);
    windowTracker = new SlidingWindowTracker();
    duplicateTracker = new ThreadDuplicateTracker();
    decisions.clear();
    for (const [id, tweet] of tweets) {
      decisions.set(id, evaluateTweet(
        tweet,
        config,
        snapshot,
        windowTracker,
        true,
        duplicateTracker,
        { viewerUid: viewer },
      ));
    }
    scheduleScan();
  }

  function applySettings(raw: unknown, force = false) {
    const next = normalizeIOSSettings(raw);
    if (!force && next.revision === settings.revision) return;
    settings = next;
    window.dispatchEvent(new CustomEvent('KXC_IOS_SYNC', { detail: { settings } }));
    recompute();
  }

  async function refreshSettings(force = false) {
    const response = await sendNative({ type: 'getState' });
    if (response?.settings) applySettings(response.settings, force);
  }

  function removeHost(record: ArticleRecord) {
    record.host?.remove();
    record.host = undefined;
  }

  function restore(article: HTMLElement, record: ArticleRecord) {
    record.cell.removeAttribute('data-kxc-ios-hidden');
    article.removeAttribute('data-kxc-ios-hidden');
    article.removeAttribute('data-kxc-ios-expanded');
    removeHost(record);
  }

  function makeCollapseHost(article: HTMLElement, record: ArticleRecord, decision: InterceptionDecision, tweet: ExtractedTweet): HTMLElement {
    const host = document.createElement('div');
    host.setAttribute('data-kxc-ios-ui', 'true');
    host.style.cssText = 'margin:0;padding:0;';
    const shadow = host.attachShadow({ mode: 'open' });
    const root = document.createElement('div');
    root.style.cssText = 'margin:8px 12px;padding:12px 14px;border:1px solid rgba(120,140,128,.35);border-radius:14px;background:#f3f8f5;color:#26352d;font:14px -apple-system,BlinkMacSystemFont,sans-serif;line-height:1.45;display:flex;align-items:center;gap:10px;flex-wrap:wrap;';
    const label = document.createElement('span');
    label.textContent = `已折叠 · ${decision.reasonText ?? '命中本地规则'}${tweet.author.screenName ? ` · @${tweet.author.screenName}` : ''}`;
    label.style.cssText = 'flex:1;min-width:180px;';
    const toggle = document.createElement('button');
    toggle.textContent = record.expanded ? '收起' : '展开查看';
    toggle.style.cssText = 'border:0;border-radius:9px;background:#dceee3;color:#155b3b;padding:7px 11px;font:600 13px -apple-system,BlinkMacSystemFont,sans-serif;cursor:pointer;';
    toggle.addEventListener('click', () => {
      record.expanded = !record.expanded;
      removeHost(record);
      processArticle(article);
    });
    const exempt = document.createElement('button');
    exempt.textContent = '豁免该账号';
    exempt.style.cssText = 'border:0;background:transparent;color:#48715b;padding:7px 2px;font:13px -apple-system,BlinkMacSystemFont,sans-serif;cursor:pointer;';
    exempt.addEventListener('click', async () => {
      exempt.textContent = '已加入白名单';
      exempt.disabled = true;
      record.expanded = true;
      processArticle(article);
      const response = await sendNative({ type: 'addWhitelist', handle: tweet.author.screenName });
      if (response?.settings) applySettings(response.settings, true);
    });
    root.append(label, toggle, exempt);
    shadow.append(root);
    return host;
  }

  function processArticle(article: HTMLElement) {
    const link = Array.from(article.querySelectorAll<HTMLAnchorElement>('a[href*="/status/"]'))
      .find((item) => item.querySelector('time')) ?? article.querySelector<HTMLAnchorElement>('a[href*="/status/"]');
    const id = link?.getAttribute('href')?.match(/\/[\w]+\/status\/(\d+)/)?.[1];
    if (!id) return;
    const tweet = tweets.get(id);
    const decision = decisions.get(id);
    let record = articles.get(article);
    if (!record || record.tweetId !== id) {
      if (record) restore(article, record);
      record = {
        tweetId: id,
        cell: article.closest<HTMLElement>('[data-testid="cellInnerDiv"]') ?? article,
        expanded: false,
      };
      articles.set(article, record);
    }
    if (!tweet || !settings.enabled || !decision?.blocked || decision.action === 'allow' || decision.action === 'badge_only') {
      restore(article, record);
      return;
    }
    if (decision.action === 'strip') {
      restore(article, record);
      record.cell.setAttribute('data-kxc-ios-hidden', 'true');
      return;
    }
    record.cell.removeAttribute('data-kxc-ios-hidden');
    if (!record.host?.isConnected) {
      removeHost(record);
      record.host = makeCollapseHost(article, record, decision, tweet);
      (article.parentElement ?? record.cell).insertBefore(record.host, article);
    }
    if (record.expanded) {
      article.removeAttribute('data-kxc-ios-hidden');
      article.setAttribute('data-kxc-ios-expanded', 'true');
    } else {
      article.setAttribute('data-kxc-ios-hidden', 'true');
      article.removeAttribute('data-kxc-ios-expanded');
    }
  }

  function scan() {
    scanFrame = 0;
    document.querySelectorAll<HTMLElement>('article[data-testid="tweet"]').forEach(processArticle);
    for (const [article, record] of articles) {
      if (!article.isConnected) {
        removeHost(record);
        articles.delete(article);
      }
    }
  }

  function scheduleScan() {
    if (scanFrame) return;
    scanFrame = window.setTimeout(scan, 16);
  }

  function ingest(detail: any) {
    if (!detail || typeof detail !== 'object') return;
    viewer = typeof detail.viewerUid === 'string' ? detail.viewerUid : undefined;
    let addedAuthor = false;
    if (detail.authorsByScreenName && typeof detail.authorsByScreenName === 'object') {
      for (const [handle, entry] of Object.entries(detail.authorsByScreenName)) {
        const author = (entry as { author?: ExtractedAuthor })?.author;
        if (!author?.restId || !author.screenName) continue;
        authors.set(handle.toLowerCase(), author);
        addedAuthor = true;
        if (authors.size > 3000) authors.delete(authors.keys().next().value!);
      }
    }
    if (detail.decisionsByTweetId && typeof detail.decisionsByTweetId === 'object') {
      for (const [id, entry] of Object.entries(detail.decisionsByTweetId)) {
        if (!/^\d+$/.test(id)) continue;
        const value = entry as { tweet?: ExtractedTweet; decision?: InterceptionDecision };
        if (!value.tweet || !value.decision) continue;
        tweets.set(id, value.tweet);
        decisions.set(id, value.decision);
        if (tweets.size > 3000) tweets.delete(tweets.keys().next().value!);
      }
    }
    if (addedAuthor) config = createEngineConfig(settings, authors);
    if (Array.isArray(detail.interceptedLogs) && detail.interceptedLogs.length > 0) {
      const logs = detail.interceptedLogs.slice(0, 100).filter((entry: any) =>
        entry && typeof entry.id === 'string' && typeof entry.tweetId === 'string' &&
        typeof entry.ruleId === 'string' && typeof entry.reasonText === 'string' &&
        typeof entry.timestamp === 'number',
      );
      if (logs.length > 0) void sendNative({ type: 'recordLogs', logs });
    }
    scheduleScan();
  }

  window.addEventListener('KXC_IOS_PROCESSED', ((event: CustomEvent) => ingest(event.detail)) as EventListener);
  window.addEventListener('KXC_IOS_PAGE_READY', () => void refreshSettings(true));
  new MutationObserver(scheduleScan).observe(document.documentElement, { childList: true, subtree: true });
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden) void refreshSettings();
  });
  window.setInterval(() => {
    if (!document.hidden) void refreshSettings();
  }, 2500);
  void refreshSettings(true);
})();
