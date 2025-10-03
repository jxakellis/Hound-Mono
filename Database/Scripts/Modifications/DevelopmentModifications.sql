-- Add color columns (run once)
ALTER TABLE logActionType
    ADD COLUMN lightModeColorHex varchar(9) NOT NULL DEFAULT '#8E8E93' AFTER supportsEndDate,
    ADD COLUMN darkModeColorHex  varchar(9) NOT NULL DEFAULT '#8E8E93' AFTER lightModeColorHex;

-- Core care
UPDATE logActionType SET lightModeColorHex='#FF9500', darkModeColorHex='#FF9F0A' WHERE internalValue='feed';
UPDATE logActionType SET lightModeColorHex='#007AFF', darkModeColorHex='#0A84FF' WHERE internalValue='water';
UPDATE logActionType SET lightModeColorHex='#FF2D55', darkModeColorHex='#FF375F' WHERE internalValue='treat';

-- Potty
UPDATE logActionType SET lightModeColorHex='#5AC8FA', darkModeColorHex='#64D2FF' WHERE internalValue='pee';
UPDATE logActionType SET lightModeColorHex='#A2845E', darkModeColorHex='#AC8E68' WHERE internalValue='poo';
UPDATE logActionType SET lightModeColorHex='#AF52DE', darkModeColorHex='#BF5AF2' WHERE internalValue='both';
UPDATE logActionType SET lightModeColorHex='#AEAEB2', darkModeColorHex='#636366' WHERE internalValue='neither';
UPDATE logActionType SET lightModeColorHex='#FF3B30', darkModeColorHex='#FF453A' WHERE internalValue='accident';

-- Activities & hygiene
UPDATE logActionType SET lightModeColorHex='#34C759', darkModeColorHex='#30D158' WHERE internalValue='walk';
UPDATE logActionType SET lightModeColorHex='#FFCC00', darkModeColorHex='#FFD60A' WHERE internalValue='brush';
UPDATE logActionType SET lightModeColorHex='#00C7BE', darkModeColorHex='#66D4CF' WHERE internalValue='bathe';

-- Health
UPDATE logActionType SET lightModeColorHex='#5856D6', darkModeColorHex='#5E5CE6' WHERE internalValue='medicine';
UPDATE logActionType SET lightModeColorHex='#32ADE6', darkModeColorHex='#40C8E0' WHERE internalValue='vaccine';
UPDATE logActionType SET lightModeColorHex='#E95A86', darkModeColorHex='#C23A66' WHERE internalValue='doctor';
UPDATE logActionType SET lightModeColorHex='#FF6B6B', darkModeColorHex='#E63946' WHERE internalValue='temperature';
UPDATE logActionType SET lightModeColorHex='#ACB5FD', darkModeColorHex='#5B67D4' WHERE internalValue='weight';

-- Schedule/behavior
UPDATE logActionType SET lightModeColorHex='#FF9E80', darkModeColorHex='#FF8A65' WHERE internalValue='wakeUp';          -- changed (distinct sunrise peach)
UPDATE logActionType SET lightModeColorHex='#4A4E9A', darkModeColorHex='#2D2F6C' WHERE internalValue='sleep';
UPDATE logActionType SET lightModeColorHex='#8D8B64', darkModeColorHex='#6E6C48' WHERE internalValue='crate';           -- changed (kennel/olive)
UPDATE logActionType SET lightModeColorHex='#274690', darkModeColorHex='#1B2A4A' WHERE internalValue='trainingSession'; -- changed (navy to avoid orange cluster)

-- Custom
UPDATE logActionType SET lightModeColorHex='#8E8E93', darkModeColorHex='#8E8E93' WHERE internalValue='custom';
