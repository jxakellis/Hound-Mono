import {
  formatDate, formatDict, formatNumber, formatUnknownString,
} from '../../../main/format/formatObject.js';
import type { LogAttributeValueType } from './LogAttributeTypeRow.js';
import { ERROR_CODES, HoundError } from '../../config/errors.js';

const dogLogAttributeValueColumns = `
  dlav.attributeValueId,
  dlav.logUUID,
  dlav.logAttributeTypeId,
  dlav.valueType,
  dlav.logAttributeOptionId,
  dlav.valueText,
  dlav.valueNumber,
  dlav.valueBoolean,
  dlav.valueDateTime
`;

type DogLogAttributeValueRow = {
  // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
  attributeValueId: number;
  logUUID: string;
  logAttributeTypeId: number;
  valueType: LogAttributeValueType;
  logAttributeOptionId?: number;
  valueText?: string;
  valueNumber?: number;
  valueBoolean?: number;
  valueDateTime?: Date;
};

type NotYetCreatedDogLogAttributeValueRow = Omit<DogLogAttributeValueRow, 'attributeValueId'>;

function initNotYetCreatedDogLogAttributeValue(logUUID: string, object?: unknown): NotYetCreatedDogLogAttributeValueRow {
  const dict = formatDict(object);
  if (dict === undefined || dict === null) {
    throw new HoundError('dict missing or invalid format', initNotYetCreatedDogLogAttributeValue, ERROR_CODES.VALUE.MISSING);
  }
  const logAttributeTypeId = formatNumber(dict['logAttributeTypeId']);
  const valueType = formatUnknownString(dict['valueType']);
  const logAttributeOptionId = formatNumber(dict['logAttributeOptionId']);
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
  if (notYetCreated === undefined) {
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
    logAttributeOptionId: undefined,
    valueText: undefined,
    valueNumber: undefined,
    valueBoolean: undefined,
    valueDateTime: undefined,
  };
  switch (v.valueType) {
    case 'option': base.logAttributeOptionId = v.logAttributeOptionId ?? undefined; break;
    case 'text': base.valueText = v.valueText ?? undefined; break;
    case 'number': base.valueNumber = v.valueNumber ?? undefined; break;
    case 'boolean': base.valueBoolean = v.valueBoolean ?? undefined; break;
    case 'datetime': base.valueDateTime = v.valueDateTime ?? undefined; break;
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
    logAttributeOptionId: undefined,
    valueText: undefined,
    valueNumber: undefined,
    valueBoolean: undefined,
    valueDateTime: undefined,
  };
  switch (v.valueType) {
    case 'option': base.logAttributeOptionId = v.logAttributeOptionId ?? undefined; break;
    case 'text': base.valueText = v.valueText ?? undefined; break;
    case 'number': base.valueNumber = v.valueNumber ?? undefined; break;
    case 'boolean': base.valueBoolean = v.valueBoolean ?? undefined; break;
    case 'datetime': base.valueDateTime = v.valueDateTime ?? undefined; break;
    default: break;
  }
  return base;
}

const ONE_SECOND_MS = 1000;

function msToSecond(ms?: number): number | undefined {
  if (ms === undefined) return undefined;
  return Math.floor(ms / ONE_SECOND_MS);
}

function isWithinThreshold(a?: Date, b?: Date, thresholdMs = ONE_SECOND_MS): boolean {
  if (a === undefined || b === undefined) return a === b;
  return Math.abs(a.getTime() - b.getTime()) <= thresholdMs;
}

function payloadEquals(
  a: NotYetCreatedDogLogAttributeValueRow,
  b: DogLogAttributeValueRow,
): boolean {
  if (a.valueType !== b.valueType) return false;
  switch (a.valueType) {
    case 'option': return (a.logAttributeOptionId ?? undefined) === (b.logAttributeOptionId ?? undefined);
    case 'text': return (a.valueText ?? undefined) === (b.valueText ?? undefined);
    case 'number': return (a.valueNumber ?? undefined) === (b.valueNumber ?? undefined);
    case 'boolean': return (a.valueBoolean ?? undefined) === (b.valueBoolean ?? undefined);
    case 'datetime': return isWithinThreshold(a.valueDateTime, b.valueDateTime, ONE_SECOND_MS);
    default: return false;
  }
}

function sigIncoming(v: NotYetCreatedDogLogAttributeValueRow): string {
  return [
    v.valueType,
    v.logAttributeTypeId,
    v.logAttributeOptionId ?? '',
    v.valueText ?? '',
    v.valueNumber ?? '',
    v.valueBoolean ?? '',
    msToSecond(v.valueDateTime?.getTime()) ?? '',
  ].join('|');
}

function sigExisting(v: DogLogAttributeValueRow): string {
  return [
    v.valueType,
    v.logAttributeTypeId,
    v.logAttributeOptionId ?? '',
    v.valueText ?? '',
    v.valueNumber ?? '',
    v.valueBoolean ?? '',
    msToSecond(v.valueDateTime?.getTime()) ?? '',
  ].join('|');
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

    // set-diff for multi
    const oldMap = new Map<string, DogLogAttributeValueRow>();
    const newMap = new Map<string, NotYetCreatedDogLogAttributeValueRow>();
    olds.forEach((o) => {
      oldMap.set(sigExisting(o), o);
    });
    news.forEach((n) => {
      newMap.set(sigIncoming(n), n);
    });

    oldMap.forEach((o, sig) => {
      if (!newMap.has(sig)) toDeleteIds.push(o.attributeValueId);
    });
    newMap.forEach((n, sig) => {
      if (!oldMap.has(sig)) toCreate.push(n);
    });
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
