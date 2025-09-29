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




INSERT INTO `logAttributeType` (`internalValue`, `readableValue`, `valueType`, `sortOrder`)
VALUES ('urine', 'Urine Color', 'option', 14)
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `valueType` = VALUES(`valueType`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `mappingLogActionTypeLogAttributeType` (`logActionTypeId`, `logAttributeTypeId`)
SELECT lat.`logActionTypeId`, latt.`logAttributeTypeId`
FROM `logActionType` AS lat
CROSS JOIN `logAttributeType` AS latt
WHERE lat.`internalValue` = 'pee'
  AND latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `logAttributeTypeId` = VALUES(`logAttributeTypeId`);

INSERT INTO `mappingLogActionTypeLogAttributeType` (`logActionTypeId`, `logAttributeTypeId`)
SELECT lat.`logActionTypeId`, latt.`logAttributeTypeId`
FROM `logActionType` AS lat
CROSS JOIN `logAttributeType` AS latt
WHERE lat.`internalValue` = 'both'
  AND latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `logAttributeTypeId` = VALUES(`logAttributeTypeId`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT latt.`logAttributeTypeId`, 'clear', 'Clear', 10
FROM `logAttributeType` AS latt
WHERE latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT latt.`logAttributeTypeId`, 'paleYellow', 'Pale Yellow', 20
FROM `logAttributeType` AS latt
WHERE latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT latt.`logAttributeTypeId`, 'darkYellow', 'Dark Yellow', 30
FROM `logAttributeType` AS latt
WHERE latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT latt.`logAttributeTypeId`, 'orange', 'Orange', 40
FROM `logAttributeType` AS latt
WHERE latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT latt.`logAttributeTypeId`, 'pinkRed', 'Pink or Red', 50
FROM `logAttributeType` AS latt
WHERE latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT latt.`logAttributeTypeId`, 'brown', 'Brown', 60
FROM `logAttributeType` AS latt
WHERE latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);

INSERT INTO `logAttributeOptionType` (`logAttributeTypeId`, `internalValue`, `readableValue`, `sortOrder`)
SELECT latt.`logAttributeTypeId`, 'cloudy', 'Cloudy', 70
FROM `logAttributeType` AS latt
WHERE latt.`internalValue` = 'urine'
ON DUPLICATE KEY UPDATE `readableValue` = VALUES(`readableValue`), `sortOrder` = VALUES(`sortOrder`);
