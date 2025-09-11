-- Add additional dog information fields
ALTER TABLE dogs
  ADD COLUMN dogDateOfBirth DATE DEFAULT NULL,
  ADD COLUMN dogSex VARCHAR(16) DEFAULT NULL,
  ADD COLUMN dogMicrochipNumber VARCHAR(64) DEFAULT NULL,
  ADD COLUMN dogLicenseNumber VARCHAR(64) DEFAULT NULL,
  ADD COLUMN dogRabiesVaccineNumber VARCHAR(64) DEFAULT NULL,
  ADD COLUMN dogIsSpayedOrNeutered TINYINT(1) NOT NULL DEFAULT 0,
  ADD COLUMN dogBreed VARCHAR(32) DEFAULT NULL,
  ADD COLUMN dogNotes VARCHAR(500) DEFAULT NULL;

-- Table to store dog related contacts (vet, insurance, etc.)
CREATE TABLE dogContacts (
  contactId bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  contactUUID char(36) NOT NULL,
  dogUUID char(36) NOT NULL,
  contactType varchar(32) NOT NULL,
  contactName varchar(64) NOT NULL,
  contactPolicyNumber varchar(64) DEFAULT NULL,
  contactAddress1 varchar(128) DEFAULT NULL,
  contactAddress2 varchar(128) DEFAULT NULL,
  contactCity varchar(64) DEFAULT NULL,
  contactState varchar(32) DEFAULT NULL,
  contactZip varchar(16) DEFAULT NULL,
  contactPhone varchar(32) DEFAULT NULL,
  contactEmail varchar(64) DEFAULT NULL,
  contactWebsite varchar(128) DEFAULT NULL,
  contactNotes varchar(500) DEFAULT NULL,
  contactCreated datetime(3) NOT NULL,
  contactCreatedBy char(64) NOT NULL,
  contactLastModified datetime(3) DEFAULT NULL,
  contactLastModifiedBy char(64) DEFAULT NULL,
  contactIsDeleted tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (contactId),
  UNIQUE KEY dc_UN_contactUUID (contactUUID),
  KEY dc_IX_dogUUID (dogUUID),
  CONSTRAINT dc_FK_dogUUID_dogs FOREIGN KEY (dogUUID) REFERENCES dogs (dogUUID) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

DELIMITER //
CREATE TRIGGER BEFORE_UPDATE_dogContacts_VALIDATE
BEFORE UPDATE ON dogContacts
FOR EACH ROW
BEGIN
  IF OLD.contactIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update contact marked as deleted';
  END IF;
END//
DELIMITER ;

-- Table defining available dog contact types and field configuration
CREATE TABLE dogContactType (
  contactTypeId bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  internalValue varchar(32) NOT NULL,
  readableValue varchar(64) NOT NULL,
  policyNumberEnabled tinyint(1) NOT NULL DEFAULT 0,
  addressEnabled tinyint(1) NOT NULL DEFAULT 1,
  phoneEnabled tinyint(1) NOT NULL DEFAULT 1,
  emailEnabled tinyint(1) NOT NULL DEFAULT 1,
  websiteEnabled tinyint(1) NOT NULL DEFAULT 0,
  notesEnabled tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (contactTypeId),
  UNIQUE KEY dct_UN_internalValue (internalValue)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
  
INSERT INTO dogContactType (internalValue, readableValue, policyNumberEnabled)
VALUES ('insurance','Insurance',1),
       ('vet','Vet',0),
       ('groomer','Groomer',0),
       ('sitter','Sitter',0);

-- Add dog walker contact type without address fields
INSERT INTO dogContactType (
  internalValue,
  readableValue,
  policyNumberEnabled,
  addressEnabled
) VALUES ('walker','Walker',0,0);

-- Convert dogContacts.contactType from string to foreign key
ALTER TABLE dogContacts
  ADD COLUMN contactTypeTemp bigint(20) unsigned DEFAULT NULL AFTER dogUUID;

ALTER TABLE dogContacts
  DROP COLUMN contactType,
  CHANGE COLUMN contactTypeTemp contactType bigint(20) unsigned NOT NULL,
  ADD CONSTRAINT dc_FK_contactType_dogContactType FOREIGN KEY (contactType) REFERENCES dogContactType (contactTypeId) ON DELETE RESTRICT ON UPDATE CASCADE;
 
ALTER TABLE dogContacts
  CHANGE COLUMN contactType contactTypeId bigint(20) unsigned NOT NULL,
  DROP FOREIGN KEY dc_FK_contactType_dogContactType,
  ADD CONSTRAINT dc_FK_contactTypeId_dogContactType FOREIGN KEY (contactTypeId) REFERENCES dogContactType (contactTypeId) ON UPDATE CASCADE;
 
