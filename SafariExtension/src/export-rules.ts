import { DEFAULT_CLOUD_KEYWORDS } from './shared/upstream/index';

export const rules = DEFAULT_CLOUD_KEYWORDS.map((rule) => ({
  id: rule.id,
  pattern: rule.pattern,
  isRegex: rule.isRegex,
  scopes: rule.scopes,
  onlyInReplies: rule.onlyInReplies ?? false,
  langGroup: rule.langGroup ?? 'universal',
  packCategory: rule.packCategory ?? '',
  note: rule.note ?? rule.id,
  enabled: rule.enabled,
}));
