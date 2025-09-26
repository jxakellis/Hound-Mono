import {
  formatDate, formatDict, formatNumber, formatUnknownString,
} from '../../../main/format/formatObject.js';
import type { LogAttributeValueType } from './LogAttributeTypeRow.js';
import { ERROR_CODES, HoundError } from '../../config/errors.js';
import { SERVER } from '../../../main/config/constants.js';

const dogLogAttributeValueColumns = `
  dlav.attributeValueId,
  dlav.logUUID,
  dlav.logAttributeTypeId,
  dlav.valueType,
  dlav.logAttributeOptionTypeId,
  dlav.logAttributeOptionTypeId AS logAttributeOptionId,
  dlav.valueText,
  dlav.valueNumber,
  dlav.valueBoolean,
  dlav.valueDateTime
`;

type DogLogAttributeValueRow = {
  // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
  attributeValueId: number
  logUUID: string
  logAttributeTypeId: number
  valueType: LogAttributeValueType
  logAttributeOptionTypeId: number | null | undefined
  // TODO FUTURE DEPRECIATE legacy logAttributeOptionId once all clients send logAttributeOptionTypeId
  logAttributeOptionId: number | null | undefined
  valueText: string | null | undefined
  valueNumber: number | null | undefined
  valueBoolean: number | null | undefined
  valueDateTime: Date | null | undefined
};

type NotYetCreatedDogLogAttributeValueRow = Omit<DogLogAttributeValueRow, 'attributeValueId'>;

function initNotYetCreatedDogLogAttributeValue(logUUID: string, object?: unknown): NotYetCreatedDogLogAttributeValueRow {
  const dict = formatDict(object);
  if (dict === undefined || dict === null) {
    throw new HoundError('dict missing or invalid format', initNotYetCreatedDogLogAttributeValue, ERROR_CODES.VALUE.MISSING);
  }
  const logAttributeTypeId = formatNumber(dict['logAttributeTypeId']);
  const valueType = formatUnknownString(dict['valueType']);
  const rawLogAttributeOptionTypeId = formatNumber(dict['logAttributeOptionTypeId']);
  // TODO FUTURE DEPRECIATE legacy logAttributeOptionId once all clients send logAttributeOptionTypeId
  const rawLogAttributeOptionId = formatNumber(dict['logAttributeOptionId']);
  if (
    rawLogAttributeOptionTypeId !== undefined && rawLogAttributeOptionTypeId !== null
    && rawLogAttributeOptionId !== undefined && rawLogAttributeOptionId !== null
    && rawLogAttributeOptionTypeId !== rawLogAttributeOptionId
  ) {
    throw new HoundError('logAttributeOptionTypeId and logAttributeOptionId mismatch', initNotYetCreatedDogLogAttributeValue, ERROR_CODES.VALUE.INVALID);
  }
  const logAttributeOptionTypeId = rawLogAttributeOptionTypeId ?? rawLogAttributeOptionId;
  const logAttributeOptionId = rawLogAttributeOptionId ?? rawLogAttributeOptionTypeId;
  const valueText = formatUnknownString(dict['valueText']);
  const valueNumber = formatNumber(dict['valueNumber']);
  const valueBoolean = formatNumber(dict['valueBoolean']);
  const valueDateTime = formatDate(dict['valueDateTime']);

  if (logAttributeTypeId === undefined || logAttributeTypeId === null) {
    throw new HoundError('logAttributeTypeId missing', initNotYetCreatedDogLogAttributeValue, ERROR_CODES.VALUE.MISSING);
  }
  if (valueType === undefined || valueType === null) {
    throw new HoundError('valueType missing', initNotYetCreatedDogLogAttributeValue, ERROR_CODES.VALUE.MISSING);
  }
  if (valueType !== 'option' && valueType !== 'text' && valueType !== 'number' && valueType !== 'boolean' && valueType !== 'datetime') {
    throw new HoundError('valueType invalid value', initNotYetCreatedDogLogAttributeValue, ERROR_CODES.VALUE.INVALID);
  }

  return {
    logUUID,
    logAttributeTypeId,
    valueType,
    logAttributeOptionTypeId,
    logAttributeOptionId,
    valueText,
    valueNumber,
    valueBoolean,
    valueDateTime,
  };
}

function initDogLogAttributeValueExisting(logUUID: string, object?: unknown): DogLogAttributeValueRow {
  const dict = formatDict(object);
  if (dict === undefined || dict === null) {
    throw new HoundError('dict missing or invalid format', initDogLogAttributeValueExisting, ERROR_CODES.VALUE.MISSING);
  }
  const notYetCreated = initNotYetCreatedDogLogAttributeValue(logUUID, dict);
  if (notYetCreated === undefined || notYetCreated === null) {
    throw new HoundError('notYetCreated missing or invalid format', initDogLogAttributeValueExisting, ERROR_CODES.VALUE.MISSING);
  }

  const attributeValueId = formatNumber(dict['attributeValueId']);
  if (attributeValueId === undefined || attributeValueId === null) {
    throw new HoundError('attributeValueId missing', initDogLogAttributeValueExisting, ERROR_CODES.VALUE.MISSING);
  }

  return {
    attributeValueId,
    ...notYetCreated,
  };
}

/** Normalize a NotYetCreated value for comparison/signature purposes. */
function normalizeNotYetCreated(
  v: NotYetCreatedDogLogAttributeValueRow,
  logUUID?: string,
): NotYetCreatedDogLogAttributeValueRow {
  const base: NotYetCreatedDogLogAttributeValueRow = {
    logUUID: logUUID ?? v.logUUID,
    logAttributeTypeId: v.logAttributeTypeId,
    valueType: v.valueType,
    logAttributeOptionTypeId: null,
    logAttributeOptionId: null,
    valueText: null,
    valueNumber: null,
    valueBoolean: null,
    valueDateTime: null,
  };
  switch (v.valueType) {
    case 'option': {
      const optionId = v.logAttributeOptionTypeId ?? v.logAttributeOptionId ?? null;
      base.logAttributeOptionTypeId = optionId;
      // TODO FUTURE DEPRECIATE legacy logAttributeOptionId assignments when clients no longer require it
      base.logAttributeOptionId = optionId;
      break;
    }
    case 'text': base.valueText = v.valueText ?? null; break;
    case 'number': base.valueNumber = v.valueNumber ?? null; break;
    case 'boolean': base.valueBoolean = v.valueBoolean ?? null; break;
    case 'datetime': base.valueDateTime = v.valueDateTime ?? null; break;
    default: break;
  }
  return base;
}

/** Normalize an existing DB row for comparison/signature purposes. */
function normalizeExisting(v: DogLogAttributeValueRow): DogLogAttributeValueRow {
  const base: DogLogAttributeValueRow = {
    attributeValueId: v.attributeValueId,
    logUUID: v.logUUID,
    logAttributeTypeId: v.logAttributeTypeId,
    valueType: v.valueType,
    logAttributeOptionTypeId: null,
    logAttributeOptionId: null,
    valueText: null,
    valueNumber: null,
    valueBoolean: null,
    valueDateTime: null,
  };
  switch (v.valueType) {
    case 'option': {
      const optionId = v.logAttributeOptionTypeId ?? v.logAttributeOptionId ?? null;
      base.logAttributeOptionTypeId = optionId;
      // TODO FUTURE DEPRECIATE legacy logAttributeOptionId assignments when clients no longer require it
      base.logAttributeOptionId = optionId;
      break;
    }
    case 'text': base.valueText = v.valueText ?? null; break;
    case 'number': base.valueNumber = v.valueNumber ?? null; break;
    case 'boolean': base.valueBoolean = v.valueBoolean ?? null; break;
    case 'datetime': base.valueDateTime = v.valueDateTime ?? null; break;
    default: break;
  }
  return base;
}

function payloadEquals(
  a: NotYetCreatedDogLogAttributeValueRow,
  b: NotYetCreatedDogLogAttributeValueRow,
): boolean {
  if (a.valueType !== b.valueType) return false;
  switch (a.valueType) {
    case 'option': {
      const aOptionId = a.logAttributeOptionTypeId ?? a.logAttributeOptionId ?? null;
      const bOptionId = b.logAttributeOptionTypeId ?? b.logAttributeOptionId ?? null;
      return aOptionId === bOptionId;
    }
    case 'text': return (a.valueText ?? null) === (b.valueText ?? null);
    case 'number': return (a.valueNumber ?? null) === (b.valueNumber ?? null);
    case 'boolean': return (a.valueBoolean ?? null) === (b.valueBoolean ?? null);
    case 'datetime': {
      const aMs = a.valueDateTime?.getTime();
      const bMs = b.valueDateTime?.getTime();
      if (aMs === undefined || aMs === null || bMs === undefined || bMs === null) return aMs === bMs;
      return Math.abs(aMs - bMs) <= SERVER.DATE_EQUALITY_TOLERANCE_MS;
    }
    default: return false;
  }
}

type LogAttributeValueDiff = {
  toCreate: NotYetCreatedDogLogAttributeValueRow[];
  toUpdate: DogLogAttributeValueRow[];
  toDeleteIds: number[];
};

/**
* Compute create / update / delete sets.
* - For 1→1 per attributeType: we emit an UPDATE if changed.
* - For multi→multi: we emit CREATES and DELETES by set-diff (no ambiguous updates).
*/
function findDogLogAttributeDiff(
  oldValues: DogLogAttributeValueRow[],
  newValuesRaw: NotYetCreatedDogLogAttributeValueRow[],
  logUUID: string,
): LogAttributeValueDiff {
  const oldByType = new Map<number, DogLogAttributeValueRow[]>();
  oldValues.forEach((o) => {
    const arr = oldByType.get(o.logAttributeTypeId) ?? [];
    arr.push(normalizeExisting(o));
    oldByType.set(o.logAttributeTypeId, arr);
  });

  const newByType = new Map<number, NotYetCreatedDogLogAttributeValueRow[]>();
  newValuesRaw.forEach((raw) => {
    const v = normalizeNotYetCreated(raw, logUUID);
    const arr = newByType.get(v.logAttributeTypeId) ?? [];
    arr.push(v);
    newByType.set(v.logAttributeTypeId, arr);
  });

  const allTypes = new Set<number>([...oldByType.keys(), ...newByType.keys()]);

  const toCreate: NotYetCreatedDogLogAttributeValueRow[] = [];
  const toUpdate: DogLogAttributeValueRow[] = [];
  const toDeleteIds: number[] = [];

  allTypes.forEach((typeId) => {
    const olds = oldByType.get(typeId) ?? [];
    const news = newByType.get(typeId) ?? [];

    if (olds.length === 1 && news.length === 1) {
      const oldRow = olds[0];
      const newRow = news[0];
      if (!payloadEquals(newRow, oldRow)) {
        toUpdate.push({
          ...newRow,
          attributeValueId: oldRow.attributeValueId,
        });
      }
      return;
    }

    // set-diff for multi with tolerant datetime comparison
    const remainingNews = [...news];
    olds.forEach((o) => {
      const idx = remainingNews.findIndex((n) => payloadEquals(n, o));
      if (idx === -1) {
        toDeleteIds.push(o.attributeValueId);
      }
      else {
        remainingNews.splice(idx, 1);
      }
    });

    // Deduplicate remaining new values so near-duplicate datetimes don't double-insert
    const dedupedRemaining: NotYetCreatedDogLogAttributeValueRow[] = [];
    remainingNews.forEach((n) => {
      if (!dedupedRemaining.some((d) => payloadEquals(d, n))) {
        dedupedRemaining.push(n);
      }
    });
    toCreate.push(...dedupedRemaining);
  });

  return { toCreate, toUpdate, toDeleteIds };
}

export {
  dogLogAttributeValueColumns,
  type DogLogAttributeValueRow,
  initDogLogAttributeValueExisting,
  type NotYetCreatedDogLogAttributeValueRow,
  initNotYetCreatedDogLogAttributeValue,
  findDogLogAttributeDiff,
};
