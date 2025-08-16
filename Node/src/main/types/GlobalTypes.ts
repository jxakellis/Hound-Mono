import type { LogActionTypeRow } from './rows/LogActionTypeRow.js';
import type { LogAttributeOptionRow } from './rows/LogAttributeOptionRow.js';
import type { LogAttributeTypeRow } from './rows/LogAttributeTypeRow.js';
import type { LogUnitTypeRow } from './rows/LogUnitTypeRow.js';
import type { MappingLogActionTypeLogAttributeTypeRow } from './rows/MappingLogActionTypeLogAttributeTypeRow.js';
import type { MappingLogActionTypeLogUnitTypeRow } from './rows/MappingLogActionTypeLogUnitTypeRow.js';
import type { MappingLogActionTypeReminderActionTypeRow } from './rows/MappingLogActionTypeReminderActionTypeRow.js';
import type { ReminderActionTypeRow } from './rows/ReminderActionTypeRow.js';

type GlobalTypes = {
    logActionType: LogActionTypeRow[]
    reminderActionType: ReminderActionTypeRow[]
    mappingLogActionTypeReminderActionType: MappingLogActionTypeReminderActionTypeRow[]
    logUnitType: LogUnitTypeRow[]
    mappingLogActionTypeLogUnitType: MappingLogActionTypeLogUnitTypeRow[]
    logAttributeType: LogAttributeTypeRow[];
    logAttributeOption: LogAttributeOptionRow[];
    mappingLogActionTypeLogAttributeType: MappingLogActionTypeLogAttributeTypeRow[];
};

export { type GlobalTypes };
