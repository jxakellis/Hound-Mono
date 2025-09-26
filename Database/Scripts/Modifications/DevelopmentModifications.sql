-- Rename logAttributeOption to logAttributeOptionType and update dependent schema.
DROP TRIGGER IF EXISTS BEFORE_INSERT_dlav_VALIDATE;
DROP TRIGGER IF EXISTS BEFORE_UPDATE_dlav_VALIDATE;

ALTER TABLE dogLogAttributeValue
  DROP FOREIGN KEY dlav_FK_logAttrOptionId_logAttrTypeId_logAttrOption;

ALTER TABLE dogLogAttributeValue
  DROP INDEX dlav_IX_logAttributeOptionId_logAttributeTypeId;

ALTER TABLE logAttributeOption
  CHANGE COLUMN logAttributeOptionId logAttributeOptionTypeId BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT;

RENAME TABLE logAttributeOption TO logAttributeOptionType;

ALTER TABLE logAttributeOptionType
  DROP INDEX lao_UN_id_type,
  ADD UNIQUE INDEX laot_UN_id_type (logAttributeOptionTypeId, logAttributeTypeId);

ALTER TABLE dogLogAttributeValue
  CHANGE COLUMN logAttributeOptionId logAttributeOptionTypeId BIGINT(20) UNSIGNED DEFAULT NULL;

ALTER TABLE dogLogAttributeValue
  ADD INDEX dlav_IX_logAttributeOptionTypeId_logAttributeTypeId (logAttributeOptionTypeId, logAttributeTypeId);

ALTER TABLE dogLogAttributeValue
  ADD CONSTRAINT dlav_FK_logAttrOptionTypeId_logAttrTypeId_logAttrOptionType
    FOREIGN KEY (logAttributeOptionTypeId, logAttributeTypeId)
    REFERENCES logAttributeOptionType (logAttributeOptionTypeId, logAttributeTypeId)
    ON UPDATE CASCADE;

DELIMITER $$
CREATE TRIGGER BEFORE_INSERT_dlav_VALIDATE
BEFORE INSERT ON dogLogAttributeValue
FOR EACH ROW
BEGIN
  DECLARE attrVT VARCHAR(16);

  SELECT valueType INTO attrVT
  FROM logAttributeType
  WHERE logAttributeTypeId = NEW.logAttributeTypeId;

  IF attrVT IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown logAttributeTypeId';
  END IF;
  IF NEW.valueType <> attrVT THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Value type does not match attribute type';
  END IF;

  IF NEW.valueType = 'option' THEN
    IF NEW.logAttributeOptionTypeId IS NULL
       OR NEW.valueText IS NOT NULL OR NEW.valueNumber IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For option, only logAttributeOptionTypeId must be set';
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM logAttributeOptionType
      WHERE logAttributeOptionTypeId = NEW.logAttributeOptionTypeId
        AND logAttributeTypeId = NEW.logAttributeTypeId
    ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Option does not belong to the attribute type';
    END IF;
  ELSEIF NEW.valueType = 'text' THEN
    IF NEW.valueText IS NULL
       OR NEW.logAttributeOptionTypeId IS NOT NULL OR NEW.valueNumber IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For text, only valueText must be set';
    END IF;
  ELSEIF NEW.valueType = 'number' THEN
    IF NEW.valueNumber IS NULL
       OR NEW.logAttributeOptionTypeId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For number, only valueNumber must be set';
    END IF;
  ELSEIF NEW.valueType = 'boolean' THEN
    IF NEW.valueBoolean IS NULL
       OR NEW.logAttributeOptionTypeId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueNumber IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For boolean, only valueBoolean must be set';
    END IF;
  ELSEIF NEW.valueType = 'datetime' THEN
    IF NEW.valueDateTime IS NULL
       OR NEW.logAttributeOptionTypeId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueNumber IS NOT NULL OR NEW.valueBoolean IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For datetime, only valueDateTime must be set';
    END IF;
  END IF;

  IF NOT EXISTS (
    SELECT 1
      FROM dogLogs dl
      JOIN mappingLogActionTypeLogAttributeType m
        ON m.logActionTypeId = dl.logActionTypeId
     WHERE dl.logUUID = NEW.logUUID
       AND m.logAttributeTypeId = NEW.logAttributeTypeId
  ) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attribute not allowed for this log action';
  END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER BEFORE_UPDATE_dlav_VALIDATE
BEFORE UPDATE ON dogLogAttributeValue
FOR EACH ROW
BEGIN
  DECLARE attrVT VARCHAR(16);

  SELECT valueType INTO attrVT
  FROM logAttributeType
  WHERE logAttributeTypeId = NEW.logAttributeTypeId;

  IF attrVT IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown logAttributeTypeId';
  END IF;
  IF NEW.valueType <> attrVT THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Value type does not match attribute type';
  END IF;

  IF NEW.valueType = 'option' THEN
    IF NEW.logAttributeOptionTypeId IS NULL
       OR NEW.valueText IS NOT NULL OR NEW.valueNumber IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For option, only logAttributeOptionTypeId must be set';
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM logAttributeOptionType
      WHERE logAttributeOptionTypeId = NEW.logAttributeOptionTypeId
        AND logAttributeTypeId = NEW.logAttributeTypeId
    ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Option does not belong to the attribute type';
    END IF;
  ELSEIF NEW.valueType = 'text' THEN
    IF NEW.valueText IS NULL
       OR NEW.logAttributeOptionTypeId IS NOT NULL OR NEW.valueNumber IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For text, only valueText must be set';
    END IF;
  ELSEIF NEW.valueType = 'number' THEN
    IF NEW.valueNumber IS NULL
       OR NEW.logAttributeOptionTypeId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For number, only valueNumber must be set';
    END IF;
  ELSEIF NEW.valueType = 'boolean' THEN
    IF NEW.valueBoolean IS NULL
       OR NEW.logAttributeOptionTypeId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueNumber IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For boolean, only valueBoolean must be set';
    END IF;
  ELSEIF NEW.valueType = 'datetime' THEN
    IF NEW.valueDateTime IS NULL
       OR NEW.logAttributeOptionTypeId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueNumber IS NOT NULL OR NEW.valueBoolean IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For datetime, only valueDateTime must be set';
    END IF;
  END IF;

  IF NOT EXISTS (
    SELECT 1
      FROM dogLogs dl
      JOIN mappingLogActionTypeLogAttributeType m
        ON m.logActionTypeId = dl.logActionTypeId
     WHERE dl.logUUID = NEW.logUUID
       AND m.logAttributeTypeId = NEW.logAttributeTypeId
  ) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attribute not allowed for this log action';
  END IF;
END$$
DELIMITER ;
