import type { LimitConstant, LengthConstant } from '../config/constants.js';
import type { LogActionTypeRow } from './rows/LogActionTypeRow.js';
import type { LogAttributeTypeRow } from './rows/LogAttributeTypeRow.js';
import type { LogUnitTypeRow } from './rows/LogUnitTypeRow.js';
import type { MappingLogActionTypeLogAttributeTypeRow } from './rows/MappingLogActionTypeLogAttributeTypeRow.js';
import type { MappingLogActionTypeLogUnitTypeRow } from './rows/MappingLogActionTypeLogUnitTypeRow.js';
import type { MappingLogActionTypeReminderActionTypeRow } from './rows/MappingLogActionTypeReminderActionTypeRow.js';
import type { ReminderActionTypeRow } from './rows/ReminderActionTypeRow.js';
import type { DogContactTypeRow } from './rows/DogContactTypeRow.js';
import type { LogAttributeOptionTypeRow } from './rows/LogAttributeOptionTypeRow.js';

type GlobalTypes = {
    logActionType: LogActionTypeRow[]
    reminderActionType: ReminderActionTypeRow[]
    mappingLogActionTypeReminderActionType: MappingLogActionTypeReminderActionTypeRow[]
    logUnitType: LogUnitTypeRow[]
    mappingLogActionTypeLogUnitType: MappingLogActionTypeLogUnitTypeRow[]
    logAttributeType: LogAttributeTypeRow[]
    logAttributeOptionType: LogAttributeOptionTypeRow[]
    // TODO FUTURE DEPRECAITE logAttributeOption
    logAttributeOption: LogAttributeOptionTypeRow[]
    mappingLogActionTypeLogAttributeType: MappingLogActionTypeLogAttributeTypeRow[]
    dogContactType: DogContactTypeRow[]
    limit: LimitConstant
    length: LengthConstant
};

export { type GlobalTypes };
