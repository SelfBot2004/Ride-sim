// Pure game-data selector. No ride machinery, assets, or real-world operating procedures.
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.LostKingdomWaterSlot = api;
})(typeof globalThis === 'object' ? globalThis : this, function () {
  'use strict';
  const IDS = Object.freeze(['lost-river-ride', 'maji']);
  const REVIEWS = Object.freeze(['geometry_review','epoch_review','footprint_review','quality_review']);
  function fail(reason) {
    return Object.freeze({site_id: 'lost-kingdom-water-site', selected: 'none', assets: Object.freeze([]), reason});
  }
  const object = v => v !== null && typeof v === 'object' && !Array.isArray(v);
  function isDate(v) {
    return typeof v === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(v)
      && Number.isFinite(Date.parse(v)) && new Date(v).toISOString().slice(0,10) === v;
  }
  const hash = v => typeof v === 'string' && /^[a-f0-9]{64}$/.test(v);
  function validReview(v) {
    return object(v) && v.result === 'passed' && hash(v.evidence_sha256)
      && typeof v.reviewer === 'string' && v.reviewer.trim().length > 0 && isDate(v.reviewed_date);
  }
  function validate(config) {
    if (!object(config) || config.schema_version !== 1 || config.site_id !== 'lost-kingdom-water-site'
        || config.default !== 'none' || !isDate(config.checked_date) || !Array.isArray(config.variants)
        || config.variants.length !== IDS.length) return false;
    if (!['unverified','independently_verified'].includes(config.footprint_status)) return false;
    if (!config.variants.every(v => object(v) && IDS.includes(v.id)
       && v.layer === (v.id === 'lost-river-ride' ? 'historical_candidate' : 'future_candidate')
       && (v.geometry === null || (object(v.geometry) && typeof v.geometry.asset_id === 'string'
         && /^[a-z0-9][a-z0-9._-]{0,99}$/.test(v.geometry.asset_id) && hash(v.geometry.asset_sha256)))
       && (v.installation_date === null || isDate(v.installation_date))
       && (v.removal_date === null || (isDate(v.removal_date) && isDate(v.installation_date)
         && v.removal_date > v.installation_date)) && object(v.evidence)
       && REVIEWS.every(k => v.evidence[k] === null || validReview(v.evidence[k])))) return false;
    return new Set(config.variants.map(v => v.id)).size === IDS.length;
  }
  // Explicitly request one variant and provide a park epoch. No inferred era or auto selection.
  // The date belongs to the in-game configuration; it does not describe public availability today.
  // Consumers replace the entire site asset list from this result, never append to an old selection.
  function select(config, request = 'none', epoch = null) {
    if (!validate(config)) return fail('invalid_config');
    if (request === 'none') return fail('explicitly_disabled');
    if (typeof request !== 'string' || !IDS.includes(request)) return fail('invalid_selection');
    if (!isDate(epoch)) return fail('unknown_epoch');
    if (config.footprint_status !== 'independently_verified') return fail('site_footprint_hold');
    const v = config.variants.find(v => v.id === request);
    if (v.geometry === null || !REVIEWS.every(k => validReview(v.evidence[k]))) return fail('phase_zero_hold');
    if (!isDate(v.installation_date)) return fail('unknown_installation');
    // Missing closure dates cannot imply indefinite operation for a historical layer.
    if (v.layer === 'historical_candidate' && v.removal_date === null) return fail('unknown_historical_end');
    if (epoch < v.installation_date || (v.removal_date !== null && epoch >= v.removal_date)) return fail('outside_verified_epoch');
    return Object.freeze({site_id: config.site_id, selected: v.id, assets: Object.freeze([
      Object.freeze({id: v.geometry.asset_id, sha256: v.geometry.asset_sha256})
    ]), reason: 'verified_selection'});
  }
  return Object.freeze({validate, select});
});
