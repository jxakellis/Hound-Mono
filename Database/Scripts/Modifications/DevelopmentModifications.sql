UPDATE `logAttributeType`
SET `sortOrder` = 15
WHERE `internalValue` = 'appetiteAmount';

INSERT INTO `logAttributeType` (`internalValue`, `readableValue`, `valueType`, `sortOrder`)
VALUES ('accidentType', 'Type', 'option', 12)
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `valueType` = VALUES(`valueType`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `mappingLogActionTypeLogAttributeType` (`logActionTypeId`, `logAttributeTypeId`)
SELECT 8, `logAttributeTypeId`
FROM `logAttributeType`
WHERE `internalValue` = 'accidentType'
ON DUPLICATE KEY UPDATE `logAttributeTypeId` = VALUES(`logAttributeTypeId`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT `logAttributeTypeId`, 'pee', 'Pee', 10
FROM `logAttributeType`
WHERE `internalValue` = 'accidentType'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT `logAttributeTypeId`, 'poo', 'Poo', 20
FROM `logAttributeType`
WHERE `internalValue` = 'accidentType'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT `logAttributeTypeId`, 'peeAndPoo', 'Pee & Poo', 30
FROM `logAttributeType`
WHERE `internalValue` = 'accidentType'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT `logAttributeTypeId`, 'vomit', 'Throw Up', 40
FROM `logAttributeType`
WHERE `internalValue` = 'accidentType'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT `logAttributeTypeId`, 'other', 'Other', 50
FROM `logAttributeType`
WHERE `internalValue` = 'accidentType'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);
