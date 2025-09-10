ALTER TABLE dogLogs
  DROP INDEX IF EXISTS dl_IX_dogUUID_logIsDeleted,
  ADD INDEX dl_IX_dogUUID_logIsDeleted (dogUUID, logIsDeleted);

 
 ALTER TABLE logActionType
  ADD COLUMN supportsEndDate TINYINT(1) NOT NULL AFTER allowsCustom;
UPDATE logActionType SET supportsEndDate = 0;
UPDATE logActionType
  SET supportsEndDate = 1
  WHERE internalValue IN ('sleep','crate','doctor','weight','walk','trainingSession','vaccine','custom');
 