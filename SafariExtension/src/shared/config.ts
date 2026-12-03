import {
  createDefaultConfig,
  createDefaultCrowdSnapshot,
  isValidDomainRule,
  normalizeDomainRule,
  type AccountListEntry,
  type CrowdBlockSnapshot,
  type ExtractedAuthor,
  type FilterConfig,
  type FilterPresetId,
} from './upstream/index';

export interface IOSKeyword {
  id: string;
  pattern: string;
  isRegex: boolean;
  enabled: boolean;
}

export interface IOSDomain {
  id: string;
  domain: string;
  enabled: boolean;
}

export interface IOSSettings {
  revision: number;
  enabled: boolean;
  preset: 'light' | 'standard' | 'strict';
  interceptionMode: 'collapse' | 'strip';
  disabledBuiltinRuleIDs: string[];
  enabledCloudLangGroups: string[];
  customKeywords: IOSKeyword[];
  domains: IOSDomain[];
  whitelistHandles: string[];
  blocklistHandles: string[];
  featureFlags: Record<string, boolean>;
  languageFilterEnabled: boolean;
  languageFilterMode: 'allow' | 'block';
  languageFilterLanguages: string[];
}

export type KnownAuthors = Map<string, ExtractedAuthor>;

const FEATURE_IDS = [
  'replySpam',
  'engagementBait',
  'highFrequency',
  'tagSpam',
  'accountQuality',
  'hidePromotedAds',
  'grokFilter',
  'domainFilter',
  'exemptFollowing',
  'exemptFollowers',
];
const LANG_GROUPS = new Set(['universal', 'zh', 'en', 'ja', 'ko', 'es', 'pt', 'fr', 'de', 'ru']);
const LANGUAGE_CODES = new Set(['zh', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'ar', 'hi', 'th', 'vi', 'id', 'tr']);
const HANDLE_RE = /^[A-Za-z0-9_]{1,15}$/;

function stringArray(value: unknown, limit: number, validator?: (item: string) => boolean): string[] {
  if (!Array.isArray(value)) return [];
  const result: string[] = [];
  const seen = new Set<string>();
  for (const item of value.slice(0, limit)) {
    if (typeof item !== 'string') continue;
    const clean = item.trim();
    if (!clean || (validator && !validator(clean)) || seen.has(clean.toLowerCase())) continue;
    seen.add(clean.toLowerCase());
    result.push(clean);
  }
  return result;
}

export function defaultIOSSettings(): IOSSettings {
  return {
    revision: 1,
    enabled: true,
    preset: 'standard',
    interceptionMode: 'collapse',
    disabledBuiltinRuleIDs: [],
    enabledCloudLangGroups: ['universal', 'en', 'zh'],
    customKeywords: [],
    domains: [],
    whitelistHandles: [],
    blocklistHandles: [],
    featureFlags: {},
    languageFilterEnabled: false,
    languageFilterMode: 'allow',
    languageFilterLanguages: ['zh', 'en', 'ja'],
  };
}

export function normalizeIOSSettings(raw: unknown): IOSSettings {
  const fallback = defaultIOSSettings();
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return fallback;
  const value = raw as Record<string, unknown>;
  const keywords: IOSKeyword[] = [];
  if (Array.isArray(value.customKeywords)) {
    for (const item of value.customKeywords.slice(0, 200)) {
      if (!item || typeof item !== 'object') continue;
      const entry = item as Record<string, unknown>;
      if (typeof entry.pattern !== 'string' || !entry.pattern.trim() || entry.pattern.length > 200) continue;
      keywords.push({
        id: typeof entry.id === 'string' && entry.id.length <= 80 ? entry.id : `custom-${keywords.length}`,
        pattern: entry.pattern.trim(),
        isRegex: entry.isRegex === true,
        enabled: entry.enabled !== false,
      });
    }
  }
  const domains: IOSDomain[] = [];
  if (Array.isArray(value.domains)) {
    for (const item of value.domains.slice(0, 200)) {
      if (!item || typeof item !== 'object') continue;
      const entry = item as Record<string, unknown>;
      if (typeof entry.domain !== 'string') continue;
      const domain = normalizeDomainRule(entry.domain);
      if (!isValidDomainRule(domain)) continue;
      domains.push({
        id: typeof entry.id === 'string' && entry.id.length <= 80 ? entry.id : `domain-${domains.length}`,
        domain,
        enabled: entry.enabled !== false,
      });
    }
  }
  const featureFlags: Record<string, boolean> = {};
  if (value.featureFlags && typeof value.featureFlags === 'object' && !Array.isArray(value.featureFlags)) {
    const rawFlags = value.featureFlags as Record<string, unknown>;
    for (const id of FEATURE_IDS) {
      if (typeof rawFlags[id] === 'boolean') featureFlags[id] = rawFlags[id];
    }
  }
  const preset = value.preset === 'light' || value.preset === 'strict' || value.preset === 'standard'
    ? value.preset
    : 'standard';
  return {
    revision: typeof value.revision === 'number' && Number.isFinite(value.revision) ? value.revision : 1,
    enabled: value.enabled !== false,
    preset,
    interceptionMode: value.interceptionMode === 'strip' ? 'strip' : 'collapse',
    disabledBuiltinRuleIDs: stringArray(value.disabledBuiltinRuleIDs, 100, (item) => item.length <= 100),
    enabledCloudLangGroups: stringArray(value.enabledCloudLangGroups, 10, (item) => LANG_GROUPS.has(item)),
    customKeywords: keywords,
    domains,
    whitelistHandles: stringArray(value.whitelistHandles, 500, (item) => HANDLE_RE.test(item)),
    blocklistHandles: stringArray(value.blocklistHandles, 500, (item) => HANDLE_RE.test(item)),
    featureFlags,
    languageFilterEnabled: value.languageFilterEnabled === true,
    languageFilterMode: value.languageFilterMode === 'block' ? 'block' : 'allow',
    languageFilterLanguages: stringArray(value.languageFilterLanguages, 15, (item) => LANGUAGE_CODES.has(item)),
  };
}

function accountMap(handles: string[], authors: KnownAuthors): Record<string, AccountListEntry> {
  const result: Record<string, AccountListEntry> = {};
  for (const handle of handles) {
    const author = authors.get(handle.toLowerCase());
    if (!author?.restId) continue;
    result[author.restId] = {
      uid: author.restId,
      screenName: author.screenName,
      name: author.name,
      addedAt: 0,
    };
  }
  return result;
}

export function createEngineConfig(settings: IOSSettings, authors: KnownAuthors): FilterConfig {
  const config = createDefaultConfig(settings.preset as Exclude<FilterPresetId, 'custom'>);
  const feature = (id: string) => settings.featureFlags[id] !== false;
  config.enabled = settings.enabled;
  config.interceptionMode = settings.interceptionMode;
  config.disabledCloudKeywordIds = [...settings.disabledBuiltinRuleIDs];
  config.enabledCloudLangGroups = settings.enabledCloudLangGroups as FilterConfig['enabledCloudLangGroups'];
  config.exemptFollowing = feature('exemptFollowing');
  config.exemptFollowers = feature('exemptFollowers');
  config.syncNativeXBlock = false;
  config.nativeXSyncMode = 'none';
  config.enableCrowdReport = false;
  config.customApiBaseUrl = '';
  config.rules.crowdBlock.enabled = false;
  config.rules.replySpam.enabled = feature('replySpam');
  config.rules.engagementBait.enabled = feature('engagementBait');
  config.rules.highFrequency.enabled = feature('highFrequency');
  config.rules.tagSpam.enabled = feature('tagSpam');
  config.rules.accountQuality.enabled = feature('accountQuality');
  config.rules.hidePromotedAds.enabled = feature('hidePromotedAds');
  config.rules.grokFilter.enabled = feature('grokFilter');
  config.rules.keywords.items = settings.customKeywords.map((item) => ({
    id: item.id,
    pattern: item.pattern,
    isRegex: item.isRegex,
    scopes: ['text'],
    enabled: item.enabled,
  }));
  config.rules.domainFilter = {
    enabled: feature('domainFilter'),
    items: settings.domains.map((item) => ({
      id: item.id,
      domain: item.domain,
      enabled: item.enabled,
    })),
  };
  config.rules.languageFilter = {
    enabled: settings.languageFilterEnabled,
    mode: settings.languageFilterMode,
    languages: settings.languageFilterLanguages,
  };
  config.whitelistUids = accountMap(settings.whitelistHandles, authors);
  config.localBlocklistUids = accountMap(settings.blocklistHandles, authors);
  return config;
}

export function emptySnapshot(): CrowdBlockSnapshot {
  return createDefaultCrowdSnapshot();
}
