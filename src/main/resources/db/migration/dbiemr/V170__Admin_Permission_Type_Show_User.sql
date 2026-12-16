USE db_iemr;

-- ==========================================================
-- V168: admin permission type of a provider admin (State / District / Block Admin)
--  1. m_user.adminPermissionType (Admin-API M_User1 / V_Showuser map it)
--  2. v_showuser re-created as in V1 plus adminPermissionType
-- Safe to re-run: the column is added only when missing; the view is replaced.
-- ==========================================================

SET @schema_name = 'db_iemr';
SET @tbl_name = 'm_user';
SET @col_name = 'adminPermissionType';
SET @col_exists = 0;
PREPARE chk_col FROM 'SELECT COUNT(*) INTO @col_exists FROM information_schema.columns WHERE table_schema = ? AND table_name = ? AND column_name = ?';
EXECUTE chk_col USING @schema_name, @tbl_name, @col_name;
DEALLOCATE PREPARE chk_col;
SET @sql = IF(@col_exists = 0,
CONCAT('ALTER TABLE ', @tbl_name, ' ADD COLUMN ', @col_name, ' VARCHAR(50) NULL COMMENT ''State Admin | District Admin | Block Admin'''),
CONCAT('SELECT ''', @tbl_name, '.', @col_name, ' already exists'''));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

CREATE OR REPLACE VIEW `v_showuser` AS select `usr`.`UserID` AS `UserID`,`usr`.`TitleID` AS `TitleID`,`usr`.`FirstName` AS `FirstName`,`usr`.`MiddleName` AS `MiddleName`,`usr`.`LastName` AS `LastName`,`usr`.`GenderID` AS `GenderID`,`usr`.`MaritalStatusID` AS `MaritalStatusID`,`usr`.`AadhaarNo` AS `AadhaarNo`,`usr`.`PAN` AS `PAN`,`usr`.`DOB` AS `DOB`,`usr`.`DOJ` AS `DOJ`,`usr`.`QualificationID` AS `QualificationID`,`usr`.`DesignationID` AS `DesignationID`,`usr`.`UserName` AS `UserName`,`usr`.`Password` AS `Password`,`usr`.`CZUserID` AS `CZUserID`,`usr`.`CZPassword` AS `CZPassword`,`usr`.`AgentID` AS `AgentID`,`usr`.`AgentPassword` AS `AgentPassword`,`usr`.`CZRole` AS `CZRole`,`usr`.`ContactNo` AS `ContactNo`,`usr`.`EmailID` AS `EmailID`,`usr`.`StatusID` AS `StatusID`,`usr`.`ServiceProviderID` AS `ServiceProviderID`,`usr`.`EmergencyContactPerson` AS `EmergencyContactPerson`,`usr`.`EmergencyContactNo` AS `EmergencyContactNo`,`usr`.`IsExternal` AS `IsExternal`,`usr`.`IsSupervisor` AS `IsSupervisor`,`usr`.`IsProviderAdmin` AS `IsProviderAdmin`,`usr`.`Remarks` AS `Remarks`,`usr`.`Deleted` AS `Deleted`,`usr`.`Processed` AS `Processed`,`usr`.`CreatedBy` AS `CreatedBy`,`usr`.`CreatedDate` AS `CreatedDate`,`usr`.`ModifiedBy` AS `ModifiedBy`,`usr`.`LastModDate` AS `LastModDate`,`titl`.`TitleName` AS `TitleName`,`gen`.`GenderName` AS `GenderName`,`usrq`.`Name` AS `UserQualification`,`desg`.`DesignationName` AS `DesignationName`,`marst`.`Status` AS `MaritalStatus`,`sta`.`Status` AS `Status`,`usrd`.`DemographicID` AS `DemographicID`,`usrd`.`FathersName` AS `FathersName`,`usrd`.`MothersName` AS `MothersName`,`usrd`.`CommunityID` AS `CommunityID`,`com`.`CommunityType` AS `CommunityType`,`usrd`.`ReligionID` AS `ReligionID`,`rel`.`ReligionType` AS `ReligionType`,`usrd`.`AddressLine1` AS `AddressLine1`,`usrd`.`AddressLine2` AS `AddressLine2`,`usrd`.`PermAddressLine1` AS `PermAddressLine1`,`usrd`.`PermAddressLine2` AS `PermAddressLine2`,`usrd`.`PermStateID` AS `PermStateID`,`usrd`.`PermDistrictID` AS `PermDistrictID`,`usrd`.`PermPinCode` AS `PermPinCode`,`usrd`.`PermanentAddress` AS `PermanentAddress`,`usrd`.`CityID` AS `CityID`,`usrd`.`DistrictID` AS `DistrictID`,`distr`.`DistrictName` AS `DistrictName`,`usrd`.`StateID` AS `StateID`,`st`.`StateName` AS `StateName`,`usrd`.`CountryID` AS `CountryID`,`cou`.`CountryName` AS `CountryName`,`usrd`.`PinCode` AS `PinCode`,`usrd`.`IsPresent` AS `IsPresent`,`usrd`.`IsPermanent` AS `IsPermanent`,`usrd`.`Deleted` AS `DemographicDeleted`,`usr`.`HealthProfessionalID` AS `HealthProfessionalID`,`usr`.`adminPermissionType` AS `adminPermissionType` from ((((((((((((`m_user` `usr` left join `m_userdemographics` `usrd` on((`usr`.`UserID` = `usrd`.`UserID`))) left join `m_title` `titl` on((`usr`.`TitleID` = `titl`.`TitleID`))) left join `m_gender` `gen` on((`usr`.`GenderID` = `gen`.`GenderID`))) left join `m_userqualification` `usrq` on((`usr`.`QualificationID` = `usrq`.`QualificationID`))) left join `m_designation` `desg` on((`usr`.`DesignationID` = `desg`.`DesignationID`))) left join `m_status` `sta` on((`usr`.`StatusID` = `sta`.`StatusID`))) left join `m_maritalstatus` `marst` on((`usr`.`MaritalStatusID` = `marst`.`MaritalStatusID`))) left join `m_community` `com` on((`usrd`.`CommunityID` = `com`.`CommunityID`))) left join `m_religion` `rel` on((`usrd`.`ReligionID` = `rel`.`ReligionID`))) left join `m_district` `distr` on((`usrd`.`DistrictID` = `distr`.`DistrictID`))) left join `m_state` `st` on((`usrd`.`StateID` = `st`.`StateID`))) left join `m_country` `cou` on((`usrd`.`CountryID` = `cou`.`CountryID`)));
