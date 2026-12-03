import {
  SlidingWindowTracker,
  ThreadDuplicateTracker,
  processGraphqlResponsePayload,
  type ExtractedAuthor,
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
  const globalKey = '__keepXCleanIOSPageLoaded__';
  if ((window as unknown as Record<string, boolean>)[globalKey]) return;
  (window as unknown as Record<string, boolean>)[globalKey] = true;

  const cacheKey = 'keepxclean.ios.settings.v1';
  let settings: IOSSettings = defaultIOSSettings();
  try {
    settings = normalizeIOSSettings(JSON.parse(localStorage.getItem(cacheKey) ?? 'null'));
  } catch {
    settings = defaultIOSSettings();
  }
  const authors: KnownAuthors = new Map();
  const windowTracker = new SlidingWindowTracker();
  const duplicateTracker = new ThreadDuplicateTracker();
  const snapshot = emptySnapshot();
  let config = createEngineConfig(settings, authors);

  function viewerUid(): string | undefined {
    const match = document.cookie.match(/(?:^|;\s*)twid=([^;]+)/);
    if (!match) return undefined;
    try {
      const uid = decodeURIComponent(match[1]).match(/u=(\d+)/)?.[1];
      return uid && /^\d{1,25}$/.test(uid) ? uid : undefined;
    } catch {
      return undefined;
    }
  }

  function rememberAuthor(author: ExtractedAuthor) {
    if (!author.screenName || !author.restId) return;
    authors.set(author.screenName.toLowerCase(), author);
    if (authors.size > 3000) authors.delete(authors.keys().next().value!);
  }

  window.addEventListener('KXC_IOS_SYNC', ((event: CustomEvent) => {
    settings = normalizeIOSSettings(event.detail?.settings);
    config = createEngineConfig(settings, authors);
    windowTracker.clear();
    duplicateTracker.clear();
    try {
      localStorage.setItem(cacheKey, JSON.stringify(settings));
    } catch {
      return;
    }
  }) as EventListener);

  function transform(rawText: string, url: string): string {
    if (!rawText || !url.includes('/graphql/')) return rawText;
    try {
      const payload = JSON.parse(rawText);
      const processed = processGraphqlResponsePayload(
        payload,
        url,
        location.pathname,
        config,
        snapshot,
        windowTracker,
        duplicateTracker,
        { viewerUid: viewerUid() },
      );
      for (const entry of Object.values(processed.authorsByScreenName)) {
        rememberAuthor(entry.author);
      }
      config = createEngineConfig(settings, authors);
      if (Object.keys(processed.decisionsByTweetId).length > 0 || processed.interceptedLogs.length > 0) {
        window.dispatchEvent(new CustomEvent('KXC_IOS_PROCESSED', {
          detail: {
            decisionsByTweetId: processed.decisionsByTweetId,
            authorsByScreenName: processed.authorsByScreenName,
            interceptedLogs: processed.interceptedLogs,
            viewerUid: viewerUid(),
          },
        }));
      }
      return processed.modified ? JSON.stringify(payload) : rawText;
    } catch {
      return rawText;
    }
  }

  interface XHRState {
    url: string;
    cachedText: string | null;
    cachedJSON: unknown;
    hasJSON: boolean;
  }

  const BaseXHR = window.XMLHttpRequest;
  const states = new WeakMap<XMLHttpRequest, XHRState>();

  function patchedText(xhr: XMLHttpRequest, state: XHRState, raw: unknown): string | null {
    if (state.cachedText !== null) return state.cachedText;
    let text: string | null = null;
    if ((xhr.responseType === '' || xhr.responseType === 'text') && typeof raw === 'string') {
      text = raw;
    } else if (xhr.responseType === 'json' && raw && typeof raw === 'object') {
      try {
        text = JSON.stringify(raw);
      } catch {
        return null;
      }
    }
    if (text === null) return null;
    state.cachedText = transform(text, state.url);
    return state.cachedText;
  }

  window.XMLHttpRequest = class KeepXCleanXHR extends BaseXHR {
    open(method: string, url: string | URL, ...rest: unknown[]): void {
      states.set(this, { url: String(url), cachedText: null, cachedJSON: null, hasJSON: false });
      Reflect.apply(super.open, this, [method, url, ...rest]);
    }

    get response(): unknown {
      const state = states.get(this);
      if (this.readyState !== 4 || !state || !state.url.includes('/graphql/')) return super.response;
      if (this.responseType === '' || this.responseType === 'text') {
        const raw = super.response;
        return patchedText(this, state, raw) ?? raw;
      }
      if (this.responseType === 'json') {
        if (state.hasJSON) return state.cachedJSON;
        const raw = super.response;
        const patched = patchedText(this, state, raw);
        if (patched === null) return raw;
        try {
          state.cachedJSON = JSON.parse(patched);
          state.hasJSON = true;
          return state.cachedJSON;
        } catch {
          return raw;
        }
      }
      return super.response;
    }

    get responseText(): string {
      const state = states.get(this);
      if (this.readyState !== 4 || !state || !state.url.includes('/graphql/') ||
          (this.responseType !== '' && this.responseType !== 'text')) return super.responseText;
      const raw = super.response;
      return patchedText(this, state, raw) ?? (typeof raw === 'string' ? raw : '');
    }
  };

  const originalFetch = window.fetch;
  window.fetch = async function (input: RequestInfo | URL, init?: RequestInit): Promise<Response> {
    const url = typeof input === 'string' ? input : input instanceof URL ? input.toString() : input.url;
    const response = await originalFetch.call(window, input, init);
    if (!url.includes('/graphql/')) return response;
    try {
      const raw = await response.clone().text();
      const modified = transform(raw, url);
      if (modified === raw) return response;
      const headers = new Headers(response.headers);
      headers.delete('content-encoding');
      headers.delete('content-length');
      const result = new Response(modified, {
        status: response.status,
        statusText: response.statusText,
        headers,
      });
      Object.defineProperties(result, {
        ok: { value: response.ok, configurable: true },
        redirected: { value: response.redirected, configurable: true },
        type: { value: response.type, configurable: true },
        url: { value: response.url, configurable: true },
      });
      return result;
    } catch {
      return response;
    }
  };

  const scanned = new WeakSet<Element>();
  function scanSSR() {
    const fragments: string[] = [];
    document.querySelectorAll('script:not([src])').forEach((script) => {
      if (scanned.has(script)) return;
      const text = script.textContent ?? '';
      if (!text.includes('Result.Ok') || !text.includes('\\"data\\"')) return;
      scanned.add(script);
      const expression = /value:("(?:\\.|[^"\\])*")/g;
      let match: RegExpExecArray | null;
      while ((match = expression.exec(text)) !== null) {
        try {
          const fragment = JSON.parse(match[1]);
          if (typeof fragment === 'string' && fragment.startsWith('{')) fragments.push(fragment);
        } catch {
          continue;
        }
      }
    });
    for (const fragment of fragments) transform(fragment, 'SSR_RELAY');
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', scanSSR, { once: true });
  } else {
    scanSSR();
  }
  window.dispatchEvent(new CustomEvent('KXC_IOS_PAGE_READY'));
})();
