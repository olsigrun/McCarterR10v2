/* jay 2/26/2024 begin */
--FIX Trademark COST ESTIMATOR MENU
DECLARE @parentId varchar(500)
DECLARE @pageId varchar(500)

Select @parentId=[Id] From tblCPiMenuItems Where [ParentId]='Trademark' And [Title]='Cost Estimator' And [Policy]='CanAccessTrademarkCostEstimator'
SELECT @pageId=[Id] FROM tblCPiMenuPages WHERE [Controller]='CostEstimator' and [Policy]='CanAccessTrademarkCostEstimator'

IF EXISTS(SELECT 1 FROM tblCPiMenuItems WHERE [PageId]=@pageId)
	UPDATE tblCPiMenuItems
	SET [ParentId]=@parentId
	WHERE [PageId]=@pageId
ELSE
	INSERT INTO tblCPiMenuItems (ParentId, [Title], [PageId], [Url], [SortOrder], [IsEnabled], [Policy], [OpenInNewWindow], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES (@parentId, 'Cost Estimator', @pageId, null, 1, 1, 'CanAccessTrademarkCostEstimator', null, 'admin', 'admin', GETDATE(), GETDATE())

GO
/* jay 2/26/2024 end */

/* ty 20240226 */
IF NOT EXISTS (SELECT 1 FROM tblDMSDisclosureStatus WHERE DisclosureStatus = 'Initial Review')
BEGIN
	INSERT INTO tblDMSDisclosureStatus (DisclosureStatus, [Description], IsDefault, CanReview, CanSubmit, LockRecord, WorkflowOrder, GroupName, CPIDiscStatus, CanCopyToClearance, CanPreview, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('Initial Review', 'Review Committee previewing submission', 0, 0, 0, 1, 4, null, 1, 0, 1, 'CPI', 'CPI', getdate(), getdate())

	INSERT INTO tblDMSDisclosureStatus (DisclosureStatus, [Description], IsDefault, CanReview, CanSubmit, LockRecord, WorkflowOrder, GroupName, CPIDiscStatus, CanCopyToClearance, CanPreview, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('Final Review', 'Review Committee reviewing submission', 0, 1, 0, 1, 5, null, 1, 0, 0, 'CPI', 'CPI', getdate(), getdate())
END
GO

UPDATE tblDMSDisclosureStatus
SET WorkflowOrder = 4, CPIDiscStatus = 1, LockRecord = 1
WHERE DisclosureStatus = 'Under Review'
GO

UPDATE tblDMSDisclosureStatus
SET WorkflowOrder = 6
WHERE DisclosureStatus IN ('Filing Needed', 'Submit to OC', 'No Further Action')
GO

UPDATE tblDMSDisclosureStatus
SET CreatedBy = 'CPI', UpdatedBy = 'CPI'
WHERE CPIDiscStatus = 1
GO

UPDATE tblDMSDisclosureStatus
SET CanReview = 0, CanPreview = 0
WHERE DisclosureStatus = 'Submitted' AND CPIDiscStatus = 1
GO


IF NOT EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'DMS' AND OptionSubKey = 'InitialReviewStatus')
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('DMS', 'InitialReviewStatus', 'Initial Review', 'Default Disclosure Status after submitting with Preview on', null, null, getdate(), getdate())

	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('DMS', 'FinalReviewStatus', 'Final Review', 'Default Disclosure Status after previewing with Preview on', null, null, getdate(), getdate())
END
GO

IF NOT EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'DMS' AND OptionSubKey = 'SignatureStatus')
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('DMS', 'SignatureStatus', 'Pending Signature', 'Default Disclosure Status before submitting with ESignature on', null, null, getdate(), getdate())
END
GO

IF NOT EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'DMS' AND OptionSubKey = 'UnderReviewStatus')
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('DMS', 'UnderReviewStatus', 'Under Review', 'Default Disclosure Status after submitting with Preview off', null, null, getdate(), getdate())
END
GO

IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'IsPendingSignature'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureStatus'))
BEGIN    
	ALTER TABLE [dbo].[tblDMSDisclosureStatus] DROP CONSTRAINT [DF_tblDMSDisclosureStatus_IsPendingSignature]

	ALTER TABLE tblDMSDisclosureStatus
	DROP COLUMN [IsPendingSignature]	
END
GO


DECLARE @screenId int, @dataSourceId int, @initialId int, @finalId int, @id int
SELECT @screenId = ScreenId FROM tblSysScreen WHERE SystemType = 'D' and FeatureType = 'QE' AND ScreenCode = 'Dms-QEmail-Submit'
SELECT @dataSourceId = DataSourceId FROM tblQEDataSource WHERE SystemType = 'D' AND DataSourceName = 'Disclosure' AND ViewName = 'vwQE_Dms_Disclosure'
IF NOT EXISTS (SELECT 1 FROM tblQEMain WHERE ScreenId = @screenId AND DataSourceID = @dataSourceId AND TemplateName = 'Default Initial Review')
BEGIN
	--INITIAL REVIEW QE
	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], FileExt, FilePrefix, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (@screenId, @dataSourceId, 'Default Initial Review', 'DmsDisclosure', null, 0, 1, 1, 'Initial Review - Disclosure Number:  {{DisclosureNumber}}', '&lt;p&gt;&lt;span style="font-family:verdana;font-size:11px;"&gt;The Invention Disclosure record below has been submitted for initial review.&lt;/span&gt;&lt;/p&gt;&lt;p&gt;&lt;span style="font-family:verdana;font-size:11px;"&gt;&lt;/span&gt;&lt;span style="font-size:11px;font-family:verdana;"&gt;&lt;span style="color:#c0504d;"&gt;&lt;strong&gt;&lt;strong style="color:#c0504d;font-family:verdana;font-size:11px;"&gt;Disclosure&lt;/strong&gt;&amp;nbsp;Number&lt;/strong&gt;:&amp;nbsp;&lt;strong&gt;{{DisclosureNumber}}&amp;nbsp;&amp;nbsp;&amp;nbsp;&lt;/strong&gt;&amp;nbsp;&amp;nbsp;&lt;/span&gt; &amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&lt;br /&gt;Disclosure&amp;nbsp;Status:&amp;nbsp;{{DisclosureStatus}}&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;Disclosure&amp;nbsp;Date:&amp;nbsp;{{DisclosureDate}} &lt;br /&gt;Title:&amp;nbsp;{{DisclosureTitle}} &lt;br /&gt;Client:&amp;nbsp;{{Client}}&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;{{ClientName}} &lt;br /&gt;Owner:&amp;nbsp;{{Owner}}&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;{{OwnerName}} &lt;br /&gt;Attorneys:&amp;nbsp;{{Attorney}} &amp;nbsp;&amp;nbsp;&lt;br /&gt;Abstract:&amp;nbsp;{{Abstract}} &lt;br /&gt;Remarks:&amp;nbsp;{{Remarks}} &lt;br /&gt;&lt;br /&gt;&lt;span style="text-decoration:underline;"&gt;Links and Images&lt;/span&gt; &lt;br /&gt;{{Images}} &lt;br /&gt;&lt;br /&gt;&lt;span style="font-size:11px;font-family:verdana;"&gt;&lt;span style="text-decoration:underline;"&gt;Inventors&lt;/span&gt; &lt;br /&gt;{{Inventors}} &lt;br /&gt;&lt;br /&gt;&lt;span style="text-decoration:underline;"&gt;Keywords&lt;/span&gt; &lt;br /&gt;{{Keywords}} &lt;br /&gt;&lt;br /&gt;&lt;/span&gt;&lt;/span&gt;&lt;span style="text-decoration:underline;font-size:11px;font-family:Verdana;"&gt;Reviewers&lt;/span&gt;&lt;span style="font-family:Verdana;"&gt;&lt;span style="font-size:11px;font-family:Verdana;"&gt;&amp;nbsp;&lt;/span&gt;&lt;br style="font-size:11px;" /&gt;&lt;span style="font-size:11px;"&gt;{{Reviewers}}&amp;nbsp;&lt;/span&gt;&lt;/span&gt;&lt;br /&gt;&lt;/p&gt;', null, '&lt;span style="font-size:12px;"&gt;Best regards,&lt;br /&gt;&lt;/span&gt;&lt;br /&gt;', 1, null, 1, null, 'English', null, null, null, 'CPI', 'CPI', getdate(), getdate())

	SELECT @initialId = SCOPE_IDENTITY()

	INSERT INTO tblQERecipient (QESetupID, RoleSourceID, SendAs, IsDefault, OrderOfEntry, RoutingOrder, AnchorCode, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT @initialId, r.RoleSourceID, r.SendAs, r.IsDefault, r.OrderOfEntry, r.RoutingOrder, r.AnchorCode, 'CPI', 'CPI', getdate(), getdate()
	FROM tblQERecipient r
	INNER JOIN tblQEMain m on r.QESetupID = m.QESetupID
	WHERE m.ScreenId = @screenId AND m.DataSourceID = @dataSourceId AND m.TemplateName = 'Default Disclosure Submission'

	--FINAL REVIEW QE
	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], FileExt, FilePrefix, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (@screenId, @dataSourceId, 'Default Final Review', 'DmsDisclosure', null, 0, 1, 1, 'Final Review - Disclosure Number:  {{DisclosureNumber}}', '&lt;p&gt;&lt;span style="font-family:verdana;font-size:11px;"&gt;The Invention Disclosure record below has been submitted for final review.&lt;/span&gt;&lt;/p&gt;&lt;p&gt;&lt;span style="font-family:verdana;font-size:11px;"&gt;&lt;/span&gt;&lt;span style="font-size:11px;font-family:verdana;"&gt;&lt;span style="color:#c0504d;"&gt;&lt;strong&gt;&lt;strong style="color:#c0504d;font-family:verdana;font-size:11px;"&gt;Disclosure&lt;/strong&gt;&amp;nbsp;Number&lt;/strong&gt;:&amp;nbsp;&lt;strong&gt;{{DisclosureNumber}}&amp;nbsp;&amp;nbsp;&amp;nbsp;&lt;/strong&gt;&amp;nbsp;&amp;nbsp;&lt;/span&gt; &amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&lt;br /&gt;Disclosure&amp;nbsp;Status:&amp;nbsp;{{DisclosureStatus}}&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;Disclosure&amp;nbsp;Date:&amp;nbsp;{{DisclosureDate}} &lt;br /&gt;Title:&amp;nbsp;{{DisclosureTitle}} &lt;br /&gt;Client:&amp;nbsp;{{Client}}&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;{{ClientName}} &lt;br /&gt;Owner:&amp;nbsp;{{Owner}}&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;&amp;nbsp;{{OwnerName}} &lt;br /&gt;Attorneys:&amp;nbsp;{{Attorney}} &amp;nbsp;&amp;nbsp;&lt;br /&gt;Abstract:&amp;nbsp;{{Abstract}} &lt;br /&gt;Remarks:&amp;nbsp;{{Remarks}} &lt;br /&gt;&lt;br /&gt;&lt;span style="text-decoration:underline;"&gt;Links and Images&lt;/span&gt; &lt;br /&gt;{{Images}} &lt;br /&gt;&lt;br /&gt;&lt;span style="font-size:11px;font-family:verdana;"&gt;&lt;span style="text-decoration:underline;"&gt;Inventors&lt;/span&gt; &lt;br /&gt;{{Inventors}} &lt;br /&gt;&lt;br /&gt;&lt;span style="text-decoration:underline;"&gt;Keywords&lt;/span&gt; &lt;br /&gt;{{Keywords}} &lt;br /&gt;&lt;br /&gt;&lt;/span&gt;&lt;/span&gt;&lt;span style="text-decoration:underline;font-size:11px;font-family:Verdana;"&gt;Reviewers&lt;/span&gt;&lt;span style="font-family:Verdana;"&gt;&lt;span style="font-size:11px;font-family:Verdana;"&gt;&amp;nbsp;&lt;/span&gt;&lt;br style="font-size:11px;" /&gt;&lt;span style="font-size:11px;"&gt;{{Reviewers}}&amp;nbsp;&lt;/span&gt;&lt;/span&gt;&lt;br /&gt;&lt;/p&gt;', null, '&lt;span style="font-size:12px;"&gt;Best regards,&lt;br /&gt;&lt;/span&gt;&lt;br /&gt;', 1, null, 1, null, 'English', null, null, null, 'CPI', 'CPI', getdate(), getdate())

	SELECT @finalId = SCOPE_IDENTITY()

	INSERT INTO tblQERecipient (QESetupID, RoleSourceID, SendAs, IsDefault, OrderOfEntry, RoutingOrder, AnchorCode, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT @finalId, r.RoleSourceID, r.SendAs, r.IsDefault, r.OrderOfEntry, r.RoutingOrder, r.AnchorCode, 'CPI', 'CPI', getdate(), getdate()
	FROM tblQERecipient r
	INNER JOIN tblQEMain m on r.QESetupID = m.QESetupID
	WHERE m.ScreenId = @screenId AND m.DataSourceID = @dataSourceId AND m.TemplateName = 'Default Disclosure Submission'
END

IF NOT EXISTS (SELECT 1 FROM tblDMSWorkflow WHERE Workflow = 'Initial Review')
BEGIN
	--INITIAL REVIEW WORKFLOW
	INSERT INTO tblDMSWorkflow (Workflow, [Description], ActiveSwitch, TriggerTypeId, TriggerValueId, CPIWorkflow, ClientFilter, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('Initial Review', 'The invention disclosure has been submitted for initial review', 1, 0, 
	(SELECT DisclosureStatusId FROM tblDMSDisclosureStatus WHERE DisclosureStatus = 'Initial Review' AND CPIDiscStatus = 1), 1, null, 'CPI', 'CPI', getdate(), getdate())

	SELECT @id = SCOPE_IDENTITY()

	INSERT INTO tblDMSWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (@id, 0, @initialId, 0, 1, 0, 'CPI', 'CPI', getdate(), getdate())

	--FINAL REVIEW WORKFLOW
	INSERT INTO tblDMSWorkflow (Workflow, [Description], ActiveSwitch, TriggerTypeId, TriggerValueId, CPIWorkflow, ClientFilter, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('Final Review', 'The invention disclosure has been submitted for final review', 1, 0, 
	(SELECT DisclosureStatusId FROM tblDMSDisclosureStatus WHERE DisclosureStatus = 'Final Review' AND CPIDiscStatus = 1), 1, null, 'CPI', 'CPI', getdate(), getdate())

	SELECT @id = SCOPE_IDENTITY()

	INSERT INTO tblDMSWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (@id, 0, @finalId, 0, 1, 0, 'CPI', 'CPI', getdate(), getdate())
END


--COPY AND DELETE
IF EXISTS (SELECT 1 FROM tblDMSWorkflow WHERE Workflow = 'Post Submission Survey')
BEGIN
	SELECT @id = WrkId FROM tblDMSWorkflow WHERE Workflow = 'Submitted' AND CPIWorkflow = 1

	INSERT INTO tblDMSWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT @id, a.ActionTypeId, a.ActionValueId, a.OrderOfEntry + 1, a.Preview, a.IncludeAttachments, 'CPI', 'CPI', getdate(), getdate()
	FROM tblDMSWorkflowAction a
	INNER JOIN tblDMSWorkflow w on a.WrkId = w.WrkId
	WHERE w.Workflow = 'Post Submission Survey'

	DELETE FROM tblDMSWorkflow WHERE Workflow = 'Post Submission Survey' OR Workflow = 'Architect Review'
	
	UPDATE tblDMSWorkflow
	SET Workflow = 'Under Review', TriggerValueId = (SELECT DisclosureStatusId FROM tblDMSDisclosureStatus WHERE DisclosureStatus = 'Under Review' AND CPIDiscStatus = 1) 
	WHERE WrkId = @id AND CPIWorkflow = 1 AND TriggerTypeId = 0
END

GO


/****** Object:  View [dbo].[vwPatCostTrackingImportTypeColumns]    Script Date: 2/27/2024 11:33:39 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER VIEW [dbo].[vwPatCostTrackingImportTypeColumns]
AS
Select
    c.name As ColumnName,
	c.is_nullable as IsNullable,
    t.name AS DataType,
    c.max_length As CharMaxLength,
	'' as Description
From 
    sys.columns As c
    Inner Join sys.table_types AS tt
        ON c.object_id = tt.type_table_object_id
    Inner Join sys.types AS t
        ON t.user_type_id = c.user_type_id
Where tt.name = 'TVP_PatCostImport' 
And c.[name] <> 'cpi_rowno'

GO


/****** Object:  View [dbo].[vwTmkCostTrackingImportTypeColumns]    Script Date: 2/27/2024 11:33:50 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




ALTER     VIEW [dbo].[vwTmkCostTrackingImportTypeColumns]
AS
Select
    c.name As ColumnName,
	c.is_nullable as IsNullable,
    t.name AS DataType,
    c.max_length As CharMaxLength,
	'' as Description
From 
    sys.columns As c
    Inner Join sys.table_types AS tt
        ON c.object_id = tt.type_table_object_id
    Inner Join sys.types AS t
        ON t.user_type_id = c.user_type_id
Where tt.name = 'TVP_TmkCostImport'
And c.[name] <> 'cpi_rowno'

GO


/****** Object:  View [dbo].[vwGmCostTrackingImportTypeColumns]    Script Date: 2/27/2024 11:33:36 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




ALTER     VIEW [dbo].[vwGmCostTrackingImportTypeColumns]
AS
Select
    c.name As ColumnName,
	c.is_nullable as IsNullable,
    t.name AS DataType,
    c.max_length As CharMaxLength,
	'' as Description
From 
    sys.columns As c
    Inner Join sys.table_types AS tt
        ON c.object_id = tt.type_table_object_id
    Inner Join sys.types AS t
        ON t.user_type_id = c.user_type_id
Where tt.name = 'TVP_GMCostImport'
And c.[name] <> 'cpi_rowno'

GO


/****** Object:  View [dbo].[vwPrdProductImportTypeColumns]    Script Date: 2/27/2024 11:33:43 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




ALTER     VIEW [dbo].[vwPrdProductImportTypeColumns]
AS
Select
    c.name As ColumnName,
	c.is_nullable as IsNullable,
    t.name AS DataType,
    c.max_length As CharMaxLength,
	Case When c.name = 'Active' Then '1 0r 0 (1=yes, 0=no)' Else'' End as Description
From 
    sys.columns As c
    Inner Join sys.table_types AS tt
        ON c.object_id = tt.type_table_object_id
    Inner Join sys.types AS t
        ON t.user_type_id = c.user_type_id
Where tt.name = 'TVP_PrdProductImport'
And c.[name] <> 'cpi_rowno'

GO

--INVENTION PRODUCT
IF (EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'PMS' AND OptionSubKey = 'IsInventionProductOn' AND OptionValue = 'yes') AND
EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'PMS' AND OptionSubKey = 'IsProductsOn' AND OptionValue = 'yes'))
BEGIN
	UPDATE tblDataImportType
	SET InUse = 1
	WHERE SystemType = 'P' AND TableType = 'TVP_DataImport_InvProduct'
END
ELSE 
BEGIN
	UPDATE tblDataImportType
	SET InUse = 0
	WHERE SystemType = 'P' AND TableType = 'TVP_DataImport_InvProduct'
END
GO

--CTRYAPP PRODUCT
IF EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'PMS' AND OptionSubKey = 'IsProductsOn' AND OptionValue = 'yes') 
BEGIN
	UPDATE tblDataImportType
	SET InUse = 1
	WHERE SystemType = 'P' AND TableType = 'TVP_DataImport_AppProduct'
END
ELSE 
BEGIN
	UPDATE tblDataImportType
	SET InUse = 0
	WHERE SystemType = 'P' AND TableType = 'TVP_DataImport_AppProduct'
END
GO

--TRADEMARK PRODUCT
IF EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'TMS' AND OptionSubKey = 'IsProductsOn' AND OptionValue = 'yes') 
BEGIN
	UPDATE tblDataImportType
	SET InUse = 1
	WHERE SystemType = 'T' AND TableType = 'TVP_DataImport_TmkProduct'
END
ELSE 
BEGIN
	UPDATE tblDataImportType
	SET InUse = 0
	WHERE SystemType = 'T' AND TableType = 'TVP_DataImport_TmkProduct'
END
GO

--GENERALMATTER PRODUCT
IF EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'GMS' AND OptionSubKey = 'IsProductsOn' AND OptionValue = 'yes') 
BEGIN
	UPDATE tblDataImportType
	SET InUse = 1
	WHERE SystemType = 'G' AND TableType = 'TVP_DataImport_GMProduct'
END
ELSE 
BEGIN
	UPDATE tblDataImportType
	SET InUse = 0
	WHERE SystemType = 'G' AND TableType = 'TVP_DataImport_GMProduct'
END
GO


--INSERT MISSING CURRENCYTYPE
IF (NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'ExRateUpdatedBy' AND Object_ID = Object_ID(N'dbo.tblCurrencyType')))
BEGIN
	EXEC('INSERT INTO tblCurrencyType (CurrencyType, [Description], [Symbol], AllowanceRate, ExchangeRate, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT cpi.CurrencyType, cpi.[Description], cpi.[Symbol], cpi.AllowanceRate, cpi.ExchangeRate, cpi.CreatedBy, cpi.UpdatedBy, cpi.DateCreated, cpi.LastUpdate
	FROM tblCurrencyType cur
	RIGHT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblCurrencyType cpi ON cur.CurrencyType = cpi.CurrencyType
	WHERE cur.CurrencyType IS NULL')
END
ELSE IF (EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'ExRateUpdatedBy' AND Object_ID = Object_ID(N'dbo.tblCurrencyType')))
BEGIN
	EXEC('INSERT INTO tblCurrencyType (CurrencyType, [Description], [Symbol], AllowanceRate, ExchangeRate, ExRateUpdatedBy, ExRateLastUpdate, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT cpi.CurrencyType, cpi.[Description], cpi.[Symbol], cpi.AllowanceRate, cpi.ExchangeRate, cpi.ExRateUpdatedBy, cpi.ExRateLastUpdate, cpi.CreatedBy, cpi.UpdatedBy, cpi.DateCreated, cpi.LastUpdate
	FROM tblCurrencyType cur
	RIGHT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblCurrencyType cpi ON cur.CurrencyType = cpi.CurrencyType
	WHERE cur.CurrencyType IS NULL')
END
GO

IF EXISTS(SELECT 1 FROM sysobjects WHERE  id = object_id(N'[dbo].[procPatCostEstimatorUpdate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
BEGIN

    --VERSION 1.0 - NO annuity cost, NO Stage/CostType
	IF (NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Stage' AND Object_ID = Object_ID(N'dbo.tblPatCECountryCost')))
		AND (NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'tblPatCEAnnuityCost'))
	BEGIN		
		EXEC('
--VERSION:1.0 - DO NOT REMOVE		
ALTER       PROCEDURE [dbo].[procPatCostEstimatorUpdate]
AS
BEGIN	
	--VERSION 1.0 - NO annuity cost, NO Stage/CostType

	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = ''Hosted CE Update''
	SELECT TOP 1 @LastRunDate = RunDate FROM tblPatCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, ''1753/1/1'')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CECountryId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp
	

	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)
		
	--CLEAN UP --END--			


	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCECountrySetup setup
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblPatCECountrySetup(Country, CaseType, EntityStatus, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)
		
		
		
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp		
		FROM tblPatCECountryCost cost
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law 
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		

		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblPatCECountryCostChild child
		INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus		
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblPatCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		INNER JOIN tblPatCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END
	   	

	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--log update
		INSERT INTO tblPatCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END

END
		')
			   		 
	END
	--VERSION 1.1 - NO annuity cost, HAS Stage/CostType
	ELSE IF (EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Stage' AND Object_ID = Object_ID(N'dbo.tblPatCECountryCost')))
		AND (NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'tblPatCEAnnuityCost'))
	BEGIN
		EXEC('
--VERSION:1.1 - DO NOT REMOVE
ALTER       PROCEDURE [dbo].[procPatCostEstimatorUpdate]
AS
BEGIN	
	--VERSION 1.1 - NO annuity cost, HAS Stage/CostType

	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = ''Hosted CE Update''
	SELECT TOP 1 @LastRunDate = RunDate FROM tblPatCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, ''1753/1/1'')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CECountryId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp		

	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)
		
	--CLEAN UP --END--			


	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCECountrySetup setup
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblPatCECountrySetup(Country, CaseType, EntityStatus, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)

		--AUX Stage and CostType
		--Stage
		INSERT INTO tblPatCEStage (Stage, [Description], StageOrder, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT law.Stage, law.[Description], law.StageOrder, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEStage law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEStage st WHERE st.Stage = law.Stage)

		--CostType
		INSERT INTO tblPatCostType (CostType, [Description], DefaultCost, CreatedBy, UpdatedBy, DateCreated, LastUpdate, UseInCE)
		SELECT law.CostType, law.[Description], law.DefaultCost, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.UseInCE
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCostType law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCostType st WHERE st.CostType = law.CostType) AND law.UseInCE = 1
		
		
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp,
		cost.Stage = law.Stage, cost.CostType = law.CostType
		FROM tblPatCECountryCost cost
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate,
		Stage, CostType)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp,
		law.Stage, law.CostType
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law 
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		

		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblPatCECountryCostChild child
		INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus		
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblPatCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		INNER JOIN tblPatCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END


	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--log update
		INSERT INTO tblPatCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END

END	
		')

	END

	--VERSION 2.0 - HAS annuity cost, HAS Stage/CostType
	ELSE IF (EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Stage' AND Object_ID = Object_ID(N'dbo.tblPatCECountryCost')))
		AND (EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'tblPatCEAnnuityCost'))
	BEGIN

		IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'CurrencyType' AND Object_ID = Object_ID(N'dbo.tblPatCEAnnuitySetup'))
		BEGIN			
			EXEC('			
			ALTER TABLE tblPatCEAnnuitySetup
			ADD [CurrencyType] [nvarchar](3) NOT NULL

			ALTER TABLE [dbo].[tblPatCEAnnuitySetup]  WITH CHECK ADD  CONSTRAINT [FK_tblPatCEAnnuitySetup_tblCurrencyType] FOREIGN KEY([CurrencyType])
			REFERENCES [dbo].[tblCurrencyType] ([CurrencyType])

			ALTER TABLE [dbo].[tblPatCEAnnuitySetup] CHECK CONSTRAINT [FK_tblPatCEAnnuitySetup_tblCurrencyType]
			')
		END

		IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'EntityStatus' AND Object_ID = Object_ID(N'dbo.tblPatCEAnnuitySetup'))
		BEGIN
			EXEC('			
			ALTER TABLE tblPatCEAnnuitySetup
			ADD [EntityStatus] [nvarchar](8) NOT NULL	
			CONSTRAINT [DF_tblPatCEAnnuitySetup_EntityStatu]  DEFAULT ('''') WITH VALUES

			/****** Object:  Index [IX_tblPatCEAnnuitySetup]    Script Date: 12/22/2023 1:20:07 PM ******/
			ALTER TABLE [dbo].[tblPatCEAnnuitySetup] DROP CONSTRAINT [IX_tblPatCEAnnuitySetup]

			SET ANSI_PADDING ON

			/****** Object:  Index [IX_tblPatCEAnnuitySetup]    Script Date: 12/22/2023 1:20:08 PM ******/
			ALTER TABLE [dbo].[tblPatCEAnnuitySetup] ADD  CONSTRAINT [IX_tblPatCEAnnuitySetup] UNIQUE NONCLUSTERED 
			(
				[Country] ASC,
				[CaseType] ASC,
				[EntityStatus] ASC
			)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
			')
		END
		
		--Update existing currencyType to USD for Tonga (TO)
		EXEC('
		UPDATE tblPatCEAnnuitySetup
		SET CurrencyType = ''USD''
		WHERE Country = ''TO'' AND CreatedBy = ''Hosted CE Update'' AND UpdatedBy = ''Hosted CE Update''
		')

		--Update CaseType for existing AnnuitySetup based on CountryLaw
		--DES/DDV
		EXEC('
		DECLARE @CEAnnuityId int
		DECLARE @Country nvarchar(5)
		DECLARE @CaseType nvarchar(max)

		SELECT CEAnnuityId, Country, CaseType, EntityStatus, CurrencyType, 0 as Processed INTO #tempD
		FROM tblPatCEAnnuitySetup setup
		WHERE (CaseType LIKE ''%DES%'' OR CaseType LIKE ''%DDV%'') AND CreatedBy = ''Hosted CE Update''
		ORDER BY Country, CaseType

		WHILE EXISTS (SELECT 1 FROM #tempD WHERE Processed = 0)
		BEGIN
			SELECT TOP 1 @CEAnnuityId = CEAnnuityId, @Country = Country FROM #tempD WHERE Processed = 0

			SELECT @CaseType = STUFF(
				(SELECT CAST(CaseType AS VARCHAR(10)) + ''|''
					  FROM tblPatCountryLaw t2
					  WHERE t2.Country = t1.Country
					  AND t2.CaseType IN (''DES'', ''DDV'')
					  ORDER BY t2.CaseType
					  FOR XML PATH('''')), 1, 0, ''|'') 
			FROM tblPatCountryLaw t1
			WHERE Country = @Country
			GROUP BY Country

			UPDATE #tempD 
			SET Processed = 1, CaseType = @CaseType
			WHERE CEAnnuityId = @CEAnnuityId

			--Update casetype
			UPDATE setup
			SET setup.CaseType = @CaseType
			FROM tblPatCEAnnuitySetup setup
			WHERE setup.CEAnnuityId = @CEAnnuityId 
				AND NOT EXISTS (SELECT 1 FROM tblPatCEAnnuitySetup setup1 
								WHERE setup.Country = setup1.Country AND @CaseType = setup1.CaseType AND setup.EntityStatus = setup1.EntityStatus AND setup.CurrencyType = setup1.CurrencyType)
		END
		
		--UTM/UDV/PUM
		SELECT CEAnnuityId, Country, CaseType, EntityStatus, CurrencyType, 0 as Processed INTO #tempU
		FROM tblPatCEAnnuitySetup setup
		WHERE (CaseType LIKE ''%UTM%'' OR CaseType LIKE ''%UDV%'' OR CaseType LIKE ''%PUM%'') AND CreatedBy = ''Hosted CE Update''
		ORDER BY Country, CaseType

		WHILE EXISTS (SELECT 1 FROM #tempU WHERE Processed = 0)
		BEGIN
			SELECT TOP 1 @CEAnnuityId = CEAnnuityId, @Country = Country FROM #tempU WHERE Processed = 0

			SELECT @CaseType = STUFF(
				(SELECT CAST(CaseType AS VARCHAR(10)) + ''|''
					  FROM tblPatCountryLaw t2
					  WHERE t2.Country = t1.Country
					  AND t2.CaseType IN (''UTM'', ''UDV'', ''PUM'')
					  ORDER BY t2.CaseType
					  FOR XML PATH('''')), 1, 0, ''|'') 
			FROM tblPatCountryLaw t1
			WHERE Country = @Country
			GROUP BY Country

			UPDATE #tempU 
			SET Processed = 1, CaseType = @CaseType
			WHERE CEAnnuityId = @CEAnnuityId

			--Update casetype
			UPDATE setup
			SET setup.CaseType = @CaseType
			FROM tblPatCEAnnuitySetup setup
			WHERE setup.CEAnnuityId = @CEAnnuityId 
				AND NOT EXISTS (SELECT 1 FROM tblPatCEAnnuitySetup setup1 
								WHERE setup.Country = setup1.Country AND @CaseType = setup1.CaseType AND setup.EntityStatus = setup1.EntityStatus AND setup.CurrencyType = setup1.CurrencyType)
		END

		IF OBJECT_ID(''tempdb..#tempD'') IS NOT NULL DROP TABLE #tempD
		IF OBJECT_ID(''tempdb..#tempU'') IS NOT NULL DROP TABLE #tempU

		')
		
		EXEC('
--VERSION:2.0 - DO NOT REMOVE
ALTER       PROCEDURE [dbo].[procPatCostEstimatorUpdate]
AS
BEGIN	
	--VERSION 2.0 - HAS annuity cost, HAS Stage/CostType

	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = ''Hosted CE Update''
	SELECT TOP 1 @LastRunDate = RunDate FROM tblPatCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, ''1753/1/1'')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CECountryId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp

	--ANNUITY SETUP/COSTS
	CREATE TABLE #tempAnnMain (RowID int IDENTITY, CEAnnuityId int, Country nvarchar(5), CaseType nvarchar(max), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempAnnMain (CEAnnuityId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CEAnnuityId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp


	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)
		
	--delete existing annuity setup if not in law db
	DELETE setup
	FROM tblPatCEAnnuitySetup setup
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	WHERE lawsetup.CEAnnuityId IS NULL AND setup.CreatedBy = @CurrentUser AND setup.UpdatedBy = @CurrentUser

	----delete existing cpi annuity costs if not in used and not in law db
	--DELETE cost
	--FROM tblPatCEAnnuityCost cost
	--INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
	--INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	--LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId AND cost.CostType = law.CostType
	--WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	----set existing cpi annuity costs to inactive if in used and not in law db
	--UPDATE cost
	--SET cost.ActiveSwitch = 0
	--FROM tblPatCEAnnuityCost cost
	--INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
	--INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	--LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId AND cost.[CostType] = law.[CostType]
	--WHERE law.CostId IS NULL AND cost.CPICost = 1 
	--CLEAN UP --END--			


	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCECountrySetup setup
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblPatCECountrySetup(Country, CaseType, EntityStatus, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)

		--AUX Stage and CostType
		--Stage
		INSERT INTO tblPatCEStage (Stage, [Description], StageOrder, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT law.Stage, law.[Description], law.StageOrder, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEStage law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEStage st WHERE st.Stage = law.Stage)

		--CostType
		INSERT INTO tblPatCostType (CostType, [Description], DefaultCost, CreatedBy, UpdatedBy, DateCreated, LastUpdate, UseInCE)
		SELECT law.CostType, law.[Description], law.DefaultCost, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.UseInCE
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCostType law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCostType st WHERE st.CostType = law.CostType) AND law.UseInCE = 1
		
		
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp,
		cost.Stage = law.Stage, cost.CostType = law.CostType
		FROM tblPatCECountryCost cost
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate,
		Stage, CostType)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp,
		law.Stage, law.CostType
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost law 
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		

		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblPatCECountryCostChild child
		INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus		
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblPatCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCostChild law
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		INNER JOIN tblPatCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END


	--SELECT * FROM #tempAnnMain
	IF EXISTS(SELECT 1 FROM #tempAnnMain)
	BEGIN

		--INSERT MISSING COUNTRIES
		INSERT INTO tblPatCountry (CPICode, Country, CountryName, CountryPaidThruCPi, Latitude, Longitude, LabelTaxSched, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CurrencyType)
		SELECT DISTINCT main.Country, main.Country, main.Country, 0, null, null, null, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.CurrencyType
		FROM #tempAnnMain main	
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup law ON main.CEAnnuityId = law.CEAnnuityId
		WHERE main.Country NOT IN (select Country from tblPatCountry)


		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCEAnnuitySetup setup
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempAnnMain main ON law.CEAnnuityId = main.CEAnnuityId

		--add new setups
		INSERT INTO tblPatCEAnnuitySetup(Country, CaseType, EntityStatus, CurrencyType, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup law
		INNER JOIN #tempAnnMain main ON law.CEAnnuityId = main.CEAnnuityId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEAnnuitySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)


		--update existing costs
		UPDATE cost
		SET cost.[CostType] = law.[CostType], 
		cost.[Y1] = law.[Y1], cost.[Y2] = law.[Y2], cost.[Y3] = law.[Y3], cost.[Y4] = law.[Y4], cost.[Y5] = law.[Y5],
		cost.[Y6] = law.[Y6], cost.[Y7] = law.[Y7], cost.[Y8] = law.[Y8], cost.[Y9] = law.[Y9], cost.[Y10] = law.[Y10],
		cost.[Y11] = law.[Y11], cost.[Y12] = law.[Y12], cost.[Y13] = law.[Y13], cost.[Y14] = law.[Y14], cost.[Y15] = law.[Y15],
		cost.[Y16] = law.[Y16], cost.[Y17] = law.[Y17], cost.[Y18] = law.[Y18], cost.[Y19] = law.[Y19], cost.[Y20] = law.[Y20],
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp
		FROM tblPatCEAnnuityCost cost
		INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId
		INNER JOIN #tempAnnMain main ON lawsetup.CEAnnuityId = main.CEAnnuityId
		WHERE cost.CPICost = 1 AND cost.CostType = law.CostType
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCEAnnuityCost([CEAnnuityId], [CostType], [CPICost], [ActiveSwitch], 
		[Y1], [Y2], [Y3], [Y4], [Y5],
		[Y6], [Y7], [Y8], [Y9], [Y10],
		[Y11], [Y12], [Y13], [Y14], [Y15],
		[Y16], [Y17], [Y18], [Y19], [Y20],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT setup.[CEAnnuityId], law.[CostType], 1, law.[ActiveSwitch], 
		law.[Y1], law.[Y2], law.[Y3], law.[Y4], law.[Y5],
		law.[Y6], law.[Y7], law.[Y8], law.[Y9], law.[Y10],
		law.[Y11], law.[Y12], law.[Y13], law.[Y14], law.[Y15],
		law.[Y16], law.[Y17], law.[Y18], law.[Y19], law.[Y20],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuityCost law 
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].dbo.tblPatCEAnnuitySetup lawsetup ON law.CEAnnuityId = lawsetup.CEAnnuityId
		INNER JOIN #tempAnnMain main ON lawsetup.CEAnnuityId = main.CEAnnuityId
		INNER JOIN tblPatCEAnnuitySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEAnnuityCost cost WHERE cost.CEAnnuityId = setup.CEAnnuityId AND cost.[CostType] = law.[CostType])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCEAnnuityCost cost WHERE cost.CEAnnuityId = setup.CEAnnuityId AND cost.[CostType] = law.[CostType])
	END


	IF EXISTS(SELECT 1 FROM #tempMain) OR EXISTS(SELECT 1 FROM #tempAnnMain)
	BEGIN
		--log update
		INSERT INTO tblPatCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END

END
		')

	END

	EXEC ('[procPatCostEstimatorUpdate]')
END
GO

IF EXISTS(SELECT 1 FROM sysobjects WHERE  id = object_id(N'[dbo].[procTmkCostEstimatorUpdate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
BEGIN
	EXEC('
--VERSION:1.0 - DO NOT REMOVE
ALTER   PROCEDURE [dbo].[procTmkCostEstimatorUpdate]
AS
BEGIN
	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = ''Hosted CE Update''
	SELECT TOP 1 @LastRunDate = RunDate FROM tblTmkCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, ''1753/1/1'')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, FeesEffDate)
	SELECT CECountryId, Country, CaseType, FeesEffDate 
	FROM [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp


	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblTmkCECountryCostChild child
	INNER JOIN tblTmkCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblTmkCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblTmkCECountryCostChild child
	INNER JOIN tblTmkCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblTmkCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblTmkCECountryCost cost
	INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
	LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblTmkCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblTmkCECountryCost cost
	INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
	LEFT JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblTmkCEQuestionCountry q WHERE cost.CostId = q.CostId)	
			
	--CLEAN UP --END--			


	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblTmkCECountrySetup setup
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblTmkCECountrySetup(Country, CaseType, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType)

		--AUX Stage and CostType
		--Stage
		INSERT INTO tblTmkCEStage (Stage, [Description], StageOrder, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT law.Stage, law.[Description], law.StageOrder, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCEStage law
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCEStage st WHERE st.Stage = law.Stage)

		--CostType
		INSERT INTO tblTmkCostType (CostType, [Description], DefaultCost, CreatedBy, UpdatedBy, DateCreated, LastUpdate, UseInCE)
		SELECT law.CostType, law.[Description], law.DefaultCost, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.UseInCE
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCostType law
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCostType st WHERE st.CostType = law.CostType) AND law.UseInCE = 1
		
		
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp,
		cost.Stage = law.Stage, cost.CostType = law.CostType
		FROM tblTmkCECountryCost cost
		INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblTmkCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate,
		Stage, CostType)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp,
		law.Stage, law.CostType
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCost law 
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblTmkCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblTmkCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		

		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblTmkCECountryCostChild child
		INNER JOIN tblTmkCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType	
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN  [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblTmkCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCostChild law
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[TestRTPatTmkGnmR10].[dbo].tblTmkCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblTmkCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType
		INNER JOIN tblTmkCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblTmkCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END
	   	
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--log update
		INSERT INTO tblTmkCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END

END
	')


	EXEC ('[procTmkCostEstimatorUpdate]')
END
GO

IF NOT EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'DMS' AND OptionSubKey = 'IsPreviewTabOn')
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('DMS', 'IsPreviewTabOn', 'yes', 'yes/no - Enable/disable Preview tab on main Disclosure screen?', null, null, getdate(), getdate())
END
GO
/* ty 20240226 end */
/* ethan 20240228 begin */
--USE [SQL_R10v2]
--GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                                                     PROCEDURE [dbo].[procWebPatCostEstimatorPrintScreen]
	(	 
		@IDs varchar(max) = null
		, @PrintRemarks bit = null
		, @LayoutFormat int = 0 --0 Summary/ 1 Details
		, @PrintChart bit = 0
		, @ShowBudget bit = 0
		, @PrintMap bit = 0
	    , @UserID varchar(max)=null
		, @ReportFormat int = 0
		, @SettingLanguageCode varchar(max)=''
		, @PrintAnnuityCost bit = 0
		)
AS
Set NoCount ON
	Declare @SettingDateFormat varchar(max) 
	Declare @SettingCurrencyFormat varchar(max) 
	Declare @RecordDelimiter varchar(max) 
	Declare @FieldDelimiter varchar(max) 

	Declare @ElementOutput bit = 0

	If @ReportFormat = 1 OR @ReportFormat = 3 OR @ReportFormat = 5
	BEGIN
	Set @ElementOutput = 1
	END

	If @ElementOutput = 1
	BEGIN
	SET @SettingDateFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportDateFormat')
	SET @SettingCurrencyFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportCurrencyFormat')
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @ExportControl bit
	SELECT @ExportControl = CONVERT(bit, COALESCE(JSON_VALUE([t0].[Settings], '$.RestrictExportControl'), 'True'))
	FROM [tblCPiUsers] AS [t] 
	LEFT JOIN ( 
	SELECT [UserId], [Settings] 
	FROM [tblCPiUserSettings] [t1] 
	LEFT JOIN [tblCPiSettings] AS [t2] ON [t1].[SettingId] = [t2].[Id] 
	WHERE ([t2].[Name] = N'UserAccountSettings') 
	) AS [t0] ON [t].[Id] = [t0].[UserId]
	Where [t].[Id] = @UserID

	if exists(SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='IsExportControlOn' And OptionValue='no')
	Begin 
		set @ExportControl = 0
	End
	
	DECLARE @t TABLE ([KeyId] [int] NOT NULL PRIMARY KEY )

	INSERT INTO @t([KeyId])
	SELECT DISTINCT [ce].[KeyId]
	FROM [tblPatCostEstimator] [ce] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [ce].[KeyId] = [t].[Id]

	Declare @CostDetail TABLE (KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, IsChild bit, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max), DataType int, Cost float)
	
	Insert Into @CostDetail
	Select * From [fnPatGetCostEstimatorCostDetail](1)

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY CE_KeyId) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY CE_KeyId ORDER BY 
				CE_CostEstimatorName
				, DATA_KeyId desc, DATA_EntityId
				, CEC_OrderOfEntry desc, CEA_OrderOfEntry
				) AS DATA_OrderOfEntry, *
				--, CEC_KeyId desc
				--, CEC_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(-- 0 CountryApplication
	SELECT DISTINCT [ce].[KeyId] AS CE_KeyId
	    , [ce].[Name] AS CE_CostEstimatorName, [CE_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId)
		, [ce].[Applicant] AS CE_Applicant, [ce].[ApplicationType] AS CE_ApplicationType
		, [ca].[AppTitle] AS CE_BaseTitle, [ca].[ApplicationStatus] AS CE_BaseApplicationStatus
		, [ca].[ParentFilDate] AS CE_BasePriorityDate
		, [ce].[FileEPO] AS CE_FileEPO, [ce].[FilePCT] AS CE_FilePCT
		, [ce].[ProjectedFilDate] AS CE_ProjectedFilDate
		, CASE	WHEN @PrintRemarks IS NULL THEN ''
				WHEN @PrintRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([ce].[Remarks],''), 32767),ISNULL([ce].[Remarks],'')) 
		  END AS [CE_Remarks]	
		, ce.CreatedBy AS CE_CreatedBy, ce.DateCreated AS CE_DateCreated, ce.UpdatedBy AS CE_UpdatedBy, ce.LastUpdate AS CE_LastUpdate
		, [CE_Countries] = CASE WHEN @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(ctry.CEC_Country,'')
								+@FieldDelimiter+' '+ISNULL(ctry.CEC_CountryName,'')
								+@FieldDelimiter+' '+ISNULL(ctry.CEC_CaseType,'')
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_CountryCost],0)),'')
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_AnnuityCost],0)),'')
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_TotalCost],0)),'')
								+Case When @LayoutFormat = 1 Then @FieldDelimiter+' '+ISNULL(ctry.[CEC_CostDetails],'') Else '' End
								)
								FROM ( 
								SELECT [cec].[EntityId] AS CEC_EntityId, [cec].[CECountryId] AS [CEC_CECountryId]
								, [cec].[KeyId] AS [CEC_KeyId]
								, [cec].[Country] AS [CEC_Country]
								, [c].[CountryName] AS [CEC_CountryName]
								, [cec].[CaseType] AS [CEC_CaseType]
								, [CEC_CountryCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source <> 'A')
								, [CEC_AnnuityCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source = 'A')
								, [CEC_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
								, [CEC_Budget] = ISNULL(cost.RemainingAmount, 0)
									, [CEC_CostDetails] = STUFF((SELECT ( Char(10)+'          ' + 
									ISNULL(detail.Stage,'')+@FieldDelimiter+' ' +
									ISNULL(detail.CostType,'')+@FieldDelimiter+' ' +
									ISNULL(detail.Description,'')+@FieldDelimiter+' '+
									Case When IsNull(detail.Answer,'')='' Then ''
									When detail.DataType = 1 Or detail.DataType = 2 Then ISNULL(FORMAT(Cast(detail.Answer AS datetime2),@SettingDateFormat,@SettingLanguageCode),'')
									When detail.DataType = 4 Then detail.Answer
									Else detail.Answer
									End
										+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(detail.Cost,0)),''))
										FROM ( 
										Select costdetail.Answer, costdetail.DataType, costdetail.Description, costdetail.Cost
										, CostType = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
											When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
											When costdetail.Source = 'A' Then ISNULL(anncost.CostType, '')
											When costdetail.Source = 'F' Then 'Fee'
											End
										, Stage = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
											When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
											When costdetail.Source = 'A' Then ''
											When costdetail.Source = 'F' Then ''
											End
										, ROW_NUMBER() OVER(PARTITION BY costdetail.[KeyId], costdetail.[Country] ORDER BY costdetail.CostId, costdetail.IsChild) AS OrderOfEntry
										From @CostDetail costdetail
										LEFT JOIN [tblPatCECountryCost] AS ctrycost ON costdetail.Source = 'C' AND ctrycost.CostId = costdetail.CostId
										LEFT JOIN [tblPatCEGeneralCost] AS gencost ON costdetail.Source = 'G' AND gencost.CostId = costdetail.CostId
										LEFT JOIN [tblPatCEAnnuitySetup] AS annsetup ON costdetail.Source = 'A' AND annsetup.CEAnnuityId = costdetail.CECountryId
										LEFT JOIN [tblPatCEAnnuityCost] AS anncost ON costdetail.Source = 'A' AND annsetup.CEAnnuityId = anncost.CEAnnuityId and anncost.CostId = costdetail.CostId
										WHERE costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country AND @LayoutFormat = 1
										) AS detail
        										Order by detail.OrderOfEntry
        										FOR XML PATH( '' )), 1, 0, '')
								, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId] ORDER BY [cec].[Country]) AS CEC_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
								LEFT JOIN [tblPatCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
								LEFT JOIN 
									(Select distinct top 100 percent t.KeyId, bm.BMId, bm.CostType, bm.Country, Year(bm.FromDate) AS [Year] --, bm.CurrencyType AS BM_CurrencyType
									, bm.ForecastCost
									, RealCost = sum(ct.InvoiceAmount)
									, RemainingAmount = bm.ForecastCost - ISNULL(sum(ct.InvoiceAmount),0)
									From @t [t]
									INNER JOIN [tblPatCostEstimator] ce WITH (NOLOCK) ON [t].[KeyId] = [ce].[KeyId] 
									INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [ce].[KeyId] = [cec].[KeyId]
									LEFT JOIN [tblPatBudgetManagement] [bm] WITH (NOLOCK) ON [bm].[Country] = [cec].[Country]
									LEFT JOIN (SELECT ct.InvoiceAmount, ct.CostType, ct.InvoiceDate, ca.Country,ca.CaseType, ct.CurrencyType FROM [tblPatCostTracking] [ct]  WITH (NOLOCK)
									INNER JOIN [tblPatCountryApplication] [ca]  WITH (NOLOCK)  ON [ca].[AppId] = [ct].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0))
									AS ct  ON ct.CostType = bm.CostType AND ([bm].Country is null OR [bm].Country = ct.Country) AND ([bm].CaseType is null OR [bm].CaseType = ct.CaseType) AND ([bm].CurrencyType is null OR [bm].CurrencyType = ct.CurrencyType) 
									AND (ct.InvoiceDate >= bm.FromDate AND ct.InvoiceDate <= bm.ToDate)
									where @ShowBudget <> 0 AND bm.CostType like '%filing%' AND (ce.ProjectedFilDate is null or (bm.FromDate >= ce.ProjectedFilDate AND bm.ToDate <= ce.ProjectedFilDate))
									group by t.KeyId, bm.BMId, bm.CostType, bm.Country, bm.FromDate, bm.CurrencyType, bm.ForecastCost) AS cost ON cec.Country = cost.Country  AND cost.KeyId = cec.KeyId
								) AS ctry
								WHERE ctry.CEC_KeyId = ce.KeyId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [tblPatCostEstimator] [ce] WITH (NOLOCK) ON [ce].[KeyId] = [t].[KeyId]
	LEFT JOIN  [tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ce].[AppId]
	LEFT JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
	LEFT JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
	
		) AS MainTable

	LEFT JOIN
	(select DATA_KeyId = CASE WHEN CEC_KeyId IS NOT null THEN CEC_KeyId
							  WHEN CEA_KeyId IS NOT null THEN CEA_KeyId
					 END,
			DATA_EntityId = CASE WHEN CEC_EntityId IS NOT null THEN CEC_EntityId
							  WHEN CEA_EntityId IS NOT null THEN CEA_EntityId
					 END
	, * from
	(
	--2 Countries
	SELECT [cec].[EntityId] AS CEC_EntityId, [cec].[CECountryId] AS [CEC_CECountryId]
		, [cec].[KeyId] AS [CEC_KeyId]
		, [cec].[Country] AS [CEC_Country]
		, [c].[CountryName] AS [CEC_CountryName]
		, [cec].[CaseType] AS [CEC_CaseType]
		, [CEC_CountryCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source <> 'A')
		, [CEC_AnnuityCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source = 'A')
		, [CEC_CountAnnuitiesNo] = (SELECT Count(cd.KeyId) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source = 'A')
		, [CEC_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
		, [CEC_Budget] = ISNULL(cost.RemainingAmount, 0)
		, ctryct.CurrencyType AS CEC_CtryCurrencyType
		, ctryct.ExchangeRate AS CEC_CtryExchangeRate
		, annct.CurrencyType AS CEC_CurrencyType
		, annct.ExchangeRate AS CEC_ExchangeRate
		, costdetail.Source AS [CEC_Source]
		, CEC_CostType = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
							  When costdetail.Source = 'A' Then ISNULL(anncost.CostType, '')
							  When costdetail.Source = 'F' Then 'Fee'
							  End
		, CEC_Stage = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
							  When costdetail.Source = 'A' Then ''
							  When costdetail.Source = 'F' Then ''
							  End
		, costdetail.[Description] AS [CEC_Description]
		, costdetail.[Answer] AS [CEC_Answer]
		, costdetail.[DataType] AS [CEC_DataType]
		, costdetail.[Cost] AS [CEC_Cost]
, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId], [cec].[CECountryId] ORDER BY [cec].[Country] desc, 
							Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
							  When costdetail.Source = 'A' Then ''
							  When costdetail.Source = 'F' Then ''
							  End desc
							  ,
							Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
							  When costdetail.Source = 'A' Then ISNULL(anncost.CostType, '')
							  When costdetail.Source = 'F' Then 'Fee'
							  End desc
							  , costdetail.CostId desc, costdetail.IsChild desc ) AS CEC_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
	LEFT JOIN [tblPatCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
	LEFT JOIN 
	(Select distinct top 100 percent t.KeyId, bm.BMId, bm.CostType, bm.Country, Year(bm.FromDate) AS [Year] --, bm.CurrencyType AS BM_CurrencyType
	, bm.ForecastCost
		, RealCost = sum(ct.InvoiceAmount)
		, RemainingAmount = bm.ForecastCost - ISNULL(sum(ct.InvoiceAmount),0)
		From @t [t]
		INNER JOIN [tblPatCostEstimator] ce WITH (NOLOCK) ON [t].[KeyId] = [ce].[KeyId] 
		INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [ce].[KeyId] = [cec].[KeyId]
		LEFT JOIN [tblPatBudgetManagement] [bm] WITH (NOLOCK) ON [bm].[Country] = [cec].[Country]
		LEFT JOIN (SELECT ct.InvoiceAmount, ct.CostType, ct.InvoiceDate, ca.Country,ca.CaseType, ct.CurrencyType FROM [tblPatCostTracking] [ct]  WITH (NOLOCK)
		INNER JOIN [tblPatCountryApplication] [ca]  WITH (NOLOCK)  ON [ca].[AppId] = [ct].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0))
		AS ct  ON ct.CostType = bm.CostType AND ([bm].Country is null OR [bm].Country = ct.Country) AND ([bm].CaseType is null OR [bm].CaseType = ct.CaseType) AND ([bm].CurrencyType is null OR [bm].CurrencyType = ct.CurrencyType) 
		AND (ct.InvoiceDate >= bm.FromDate AND ct.InvoiceDate <= bm.ToDate)
		where @ShowBudget <> 0 AND bm.CostType like '%filing%' AND (ce.ProjectedFilDate is null or (bm.FromDate >= ce.ProjectedFilDate AND bm.ToDate <= ce.ProjectedFilDate))
		group by t.KeyId, bm.BMId, bm.CostType, bm.Country, bm.FromDate, bm.CurrencyType, bm.ForecastCost) AS cost ON cec.Country = cost.Country  AND cost.KeyId = cec.KeyId
	LEFT JOIN @CostDetail AS costdetail ON costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country
	LEFT JOIN [tblPatCECountryCost] AS ctrycost ON costdetail.Source = 'C' AND ctrycost.CostId = costdetail.CostId
	LEFT JOIN [tblPatCEGeneralCost] AS gencost ON costdetail.Source = 'G' AND gencost.CostId = costdetail.CostId
	LEFT JOIN [tblPatCEAnnuitySetup] AS annsetup ON costdetail.Source = 'A' AND annsetup.CEAnnuityId = costdetail.CECountryId
	LEFT JOIN [tblPatCEAnnuityCost] AS anncost ON costdetail.Source = 'A' AND annsetup.CEAnnuityId = anncost.CEAnnuityId and anncost.CostId = costdetail.CostId

	LEFT JOIN (Select distinct cec2.KeyId, cec2.EntityId, annct2.CurrencyType, annct2.ExchangeRate FROM @t [t2] 
	INNER JOIN [tblPatCostEstimatorCountry] cec2 WITH (NOLOCK) ON [t2].[KeyId] = [cec2].[KeyId]
	LEFT JOIN @CostDetail AS costdetail2 ON costdetail2.Source = 'A' AND costdetail2.KeyId = [t2].[KeyId] AND cec2.Country = costdetail2.Country
	LEFT JOIN [tblPatCEAnnuitySetup] AS annsetup2 ON annsetup2.CEAnnuityId = costdetail2.CECountryId
	LEFT JOIN tblCurrencyType AS annct2 ON annsetup2.CurrencyType = annct2.CurrencyType
	) AS annct ON t.KeyId = annct.KeyId AND cec.EntityId = annct.EntityId

	LEFT JOIN (Select distinct cec3.KeyId, cec3.EntityId, ctryct3.CurrencyType, ctryct3.ExchangeRate FROM @t [t3] 
	INNER JOIN [tblPatCostEstimatorCountry] cec3 WITH (NOLOCK) ON [t3].[KeyId] = [cec3].[KeyId]
	LEFT JOIN @CostDetail AS costdetail3 ON costdetail3.Source = 'C' AND cec3.CECountryId = costdetail3.CECountryId
	LEFT JOIN [tblPatCECountrySetup] AS ctrysetup3 ON ctrysetup3.CECountryId = costdetail3.CECountryId
	LEFT JOIN tblCurrencyType AS ctryct3 ON ctrysetup3.CurrencyType = ctryct3.CurrencyType
	) AS ctryct ON t.KeyId = ctryct.KeyId AND cec.EntityId = ctryct.EntityId
	WHERE (@ElementOutput<>1 OR @ReportFormat=1)
	) AS Countries

	FULL OUTER JOIN

	-- 3 Annuity Details
	(SELECT [cec].[EntityId] AS CEA_EntityId, [cec].[CECountryId] AS [CEA_CECountryId]
		, [cec].[KeyId] AS [CEA_KeyId]
		, anncost.CostType AS CEA_CostType
		--, RowNumber AS CEA_RowNumber
		, anncost.Y1 AS CEA_Y1, anncost.Y2 AS CEA_Y2, anncost.Y3 AS CEA_Y3, anncost.Y4 AS CEA_Y4, anncost.Y5 AS CEA_Y5
		, anncost.Y6 AS CEA_Y6, anncost.Y7 AS CEA_Y7, anncost.Y8 AS CEA_Y8, anncost.Y9 AS CEA_Y9, anncost.Y10 AS CEA_Y10
		, anncost.Y11 AS CEA_Y11, anncost.Y12 AS CEA_Y12, anncost.Y13 AS CEA_Y13, anncost.Y14 AS CEA_Y14, anncost.Y15 AS CEA_Y15
		, anncost.Y16 AS CEA_Y16, anncost.Y17 AS CEA_Y17, anncost.Y18 AS CEA_Y18, anncost.Y19 AS CEA_Y19, anncost.Y20 AS CEA_Y20
		, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId], [cec].[CECountryId] ORDER BY [cec].[Country]
							  , costdetail.CostId) AS CEA_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
	LEFT JOIN [tblPatCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
	INNER JOIN @CostDetail AS costdetail ON costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country AND costdetail.Source='A'
	LEFT JOIN [tblPatCEAnnuitySetup] AS annsetup ON annsetup.CEAnnuityId = costdetail.CECountryId
	LEFT JOIN [tblPatCEAnnuityCost] AS anncost ON annsetup.CEAnnuityId = anncost.CEAnnuityId and anncost.CostId = costdetail.CostId
	--CROSS APPLY (SELECT  1 AS RowNumber
	--UNION SELECT 2 AS RowNumber) AS rowHelper
	
	where @LayoutFormat = 1
		) AS Annuities
	ON 1=0
		
	) AS SubTable
	ON MainTable.CE_KeyId = SubTable.DATA_KeyId
	) AS DataTable
GO
/* ethan 20240228 end */

/* ty 20240229 */
--20240229
IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'ExRateUpdatedBy'
          AND Object_ID = Object_ID(N'dbo.tblCurrencyType'))
BEGIN    
	EXEC('
UPDATE tblCurrencyType SET ExchangeRate = 0.2723, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AED'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01379, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AFN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01036, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ALL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002439, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5495, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ANG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001163, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AOA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001187, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ARS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.6496, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AUD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5435, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AWG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5865, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4902, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.009091, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BDT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5524, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.6532, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BHD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000348, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BIF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.743, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1429, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BOB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2011, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BRL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01206, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BTN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0723, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BWP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.305, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BYN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4918, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7366, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1305, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CHF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 38.125, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001034, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1391, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CNY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002546, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''COP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001942, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CRC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CUP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0097, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CVE'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04264, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CZK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005601, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DJF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.145, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DKK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01698, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00741, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00004, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ECS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06904, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.03231, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EGP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01754, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ETB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.0804, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4377, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FJD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.266, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FKP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2619, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3729, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GEL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0787, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GHS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.266, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GIP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0147, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000115, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GNF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GTQ'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.004752, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1277, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0404, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HNL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1419, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HRK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00749, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HTG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002752, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HUF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00006361, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IDR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2798, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ILS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01206, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''INR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000763, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IQD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000238, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IRR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00722, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ISK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00638, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.4085, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JOD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.006668, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JPY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00678, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01118, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KGS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000245, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KHR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002195, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KMF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2518, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KPW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0007479, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KRW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 3.2485, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1976, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002214, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KZT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000477, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LAK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000011, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003229, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05208, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LSL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2066, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.09917, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0561, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MDL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002195, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MGA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0176, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00047, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MMK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002917, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MNT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1239, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02494, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MRU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0218, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06452, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MVR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00059, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MWK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05863, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MXN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2106, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MYR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01552, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05211, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000618, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02703, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NIO'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.09409, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NOK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00754, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NPR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.6086, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.5973, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''OMR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.9998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PAB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2641, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PEN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2575, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PGK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01778, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00358, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2503, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PLN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0001365, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PYG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2742, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''QAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2173, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RON'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00921, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01093, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RUB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000778, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RWF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2666, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1154, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06731, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SCR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00166, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SDG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0964, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.743, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SGD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.265, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000437, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SLL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001739, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SOS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02796, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04322, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''STN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1142, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SVC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00008, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SYP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05209, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SZL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02783, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''THB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0909, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TJS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2857, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TMT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3206, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.032, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TRY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1465, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TTD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.03159, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003914, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02614, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UAH'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002545, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UGX'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02554, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UYU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00007998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02766, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00004055, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00805, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VUV'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.354, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''WST'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001605, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XAF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3676, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XCD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001641, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XOF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.009, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XPF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003992, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''YER'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05211, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0426, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZMW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
')
END
GO
/* ty 20240229 end */

/* ronald 20240301*/

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procWebPatInventorAwardsUpdate] (@System VARCHAR(3), @BasedOn NVARCHAR(20), @Id INT, @UserName NVARCHAR(20))
AS
SET NOCOUNT ON

DECLARE @CurrentTime DATETIME2(7) = GetDate()
DECLARE @AppIdDeleted TABLE ([AppId] INT)

IF @System = 'Pat'
BEGIN
	IF @BasedOn = 'Filing'
	BEGIN
		--Filed Awards
		SELECT CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END AS AppId, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt2.AppId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt2.AppId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = aty.AwardType, AwardDate = CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.FilDate ELSE ca.FilDate END, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
		INTO #FiledAwards
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn = 'Filing'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON @Id = ca.AppId AND (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%')
		--LEFT JOIN [tblPatCountryApplication] caFirstFiled WITH (NOLOCK) ON ac.FirstFiled = 1 AND caFirstFiled.AppId IN (
		--		SELECT *
		--		FROM dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.AwardCriteriaId, 0))
		--		)
		OUTER APPLY (SELECT AppId, FilDate FROM dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.AwardCriteriaId, 0))) caFirstFiled
		INNER JOIN (
			SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
					PARTITION BY AppId ORDER BY OrderOfEntry
					)
			FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
			LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
			WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
			) AS invt ON CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt.AppId
		WHERE ((isnull(ac.FirstFiled, 0) = 0 AND ca.FilDate IS NOT NULL AND (ac.EffStartDate IS NULL OR ca.FilDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR ca.FilDate <= ac.EffEndDate)) OR (ac.FirstFiled = 1 AND (ac.EffStartDate IS NULL OR caFirstFiled.FilDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR caFirstFiled.FilDate <= ac.EffEndDate))) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt2.AppId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt2.AppId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)) AND st.ActiveSwitch = 1

		--DELETE old first filed
		DELETE old
		FROM [tblPatInventorAppAward] old
		INNER JOIN #FiledAwards awrd ON old.AwardCriteriaId = awrd.AwardCriteriaId
		INNER JOIN tblPatInventorAwardCriteria ac ON awrd.AwardCriteriaId = ac.AwardCriteriaId AND ac.FirstFiled = 1
		INNER JOIN tblPatCountryApplication ca WITH (NOLOCK) ON awrd.AppId = ca.AppId
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId
		INNER JOIN (
			SELECT AppId, ca.CaseNumber, i.FamilyNumber
			FROM tblPatCountryApplication ca WITH (NOLOCK)
			INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId
			) family ON (family.CaseNumber = i.CaseNumber OR (ISNULL(i.FamilyNumber, '') <> '' AND family.FamilyNumber = i.FamilyNumber)) AND old.AppId = family.AppId -- AND (awrd.AppId <> family.AppId) 
		WHERE old.PaymentDate IS NULL
		
		--DELETE old rewards
		DELETE old
		FROM [tblPatInventorAppAward] old WITH (NOLOCK)
		WHERE old.AppId = @Id AND old.AwardType In (SELECT AwardType FROM tblPatInventorAwardType WHERE BasedOn = 'Filing') AND old.PaymentDate IS NULL

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
		SELECT new.[AppId], new.[InventorId], new.[Amount], new.[AwardType], new.[AwardDate], new.[CreatedBy], new.[UpdatedBy], new.[DateCreated], new.[LastUpdate], new.[AwardCriteriaId]
		FROM [tblPatInventorAppAward] old WITH (NOLOCK)
		RIGHT JOIN #FiledAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.AppId = new.AppId
		WHERE old.AppId IS NULL
	END

	IF @BasedOn = 'Issue'
	BEGIN
		--Issued Awards
		SELECT CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END AS AppId, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
			CASE WHEN (
						SELECT Count(invt2.InventorId)
						FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
						WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt2.AppId
						) <= ac.NoOfInventors THEN (
							SELECT Count(invt2.InventorId)
							FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
							WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt2.AppId
							) ELSE ac.NoOfInventors END
			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = aty.AwardType, AwardDate = CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.IssDate ELSE ca.IssDate END, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
		INTO #IssuedAwards
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn = 'Issue'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON @Id = ca.AppId AND (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%')
		OUTER APPLY (SELECT AppId, IssDate FROM dbo.fnGetFirstIssueFamilyAppIds(ca.AppId, isnull(ac.AwardCriteriaId, 0))) caFirstGranted
		INNER JOIN (
			SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
					PARTITION BY AppId ORDER BY OrderOfEntry
					)
			FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
			LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
			WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
			) AS invt ON CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt.AppId
		WHERE ((isnull(ac.FirstGranted, 0) = 0 AND ca.IssDate IS NOT NULL AND (ac.EffStartDate IS NULL OR ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR ca.IssDate <= ac.EffEndDate)) 
				OR (ac.FirstGranted = 1 AND (ac.EffStartDate IS NULL OR caFirstGranted.IssDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR caFirstGranted.IssDate <= ac.EffEndDate)))
			AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt2.AppId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt2.AppId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)) AND st.ActiveSwitch = 1
		
		--SELECT * FROM #IssuedAwards

		--DELETE old first granted
		DELETE old
		FROM [tblPatInventorAppAward] old
		INNER JOIN #IssuedAwards awrd ON old.AwardCriteriaId = awrd.AwardCriteriaId
		INNER JOIN tblPatInventorAwardCriteria ac WITH (NOLOCK) ON awrd.AwardCriteriaId = ac.AwardCriteriaId AND ac.FirstGranted = 1
		INNER JOIN tblPatCountryApplication ca WITH (NOLOCK) ON awrd.AppId = ca.AppId
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId
		INNER JOIN (
			SELECT AppId, ca.CaseNumber, i.FamilyNumber
			FROM tblPatCountryApplication ca WITH (NOLOCK)
			INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId
			) family ON (family.CaseNumber = i.CaseNumber OR (ISNULL(i.FamilyNumber, '') <> '' AND family.FamilyNumber = i.FamilyNumber)) AND old.AppId = family.AppId -- AND (awrd.AppId <> family.AppId) 
		WHERE old.PaymentDate IS NULL

		--DELETE old rewards
		DELETE old
		FROM [tblPatInventorAppAward] old WITH (NOLOCK)
		WHERE old.AppId = @Id AND old.AwardType In (SELECT AwardType FROM tblPatInventorAwardType WHERE BasedOn = 'Issue') AND old.PaymentDate IS NULL

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
		SELECT new.[AppId], new.[InventorId], new.[Amount], new.[AwardType], new.[AwardDate], new.[CreatedBy], new.[UpdatedBy], new.[DateCreated], new.[LastUpdate], new.[AwardCriteriaId]
		FROM [tblPatInventorAppAward] old WITH (NOLOCK)
		RIGHT JOIN #IssuedAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.AppId = new.AppId
		WHERE old.AppId IS NULL
	END

	IF @BasedOn = 'Disclosure'
	BEGIN
		--Disclosure Awards
		SELECT ca.AppId, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = aty.AwardType, AwardDate = i.DisclosureDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
		INTO #DisclosureAwards
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn = 'Disclosure'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
		INNER JOIN (
			SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
					PARTITION BY AppId ORDER BY OrderOfEntry
					)
			FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
			LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
			WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
			) AS invt ON ca.AppId = invt.AppId
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%') AND i.InvId = @Id
		WHERE (ac.EffStartDate IS NULL OR i.DisclosureDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR i.DisclosureDate <= ac.EffEndDate) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)) AND st.ActiveSwitch = 1

		--Delete all unpaid
		DELETE old
		FROM [tblPatInventorAppAward] old WITH (NOLOCK)
		INNER JOIN tblPatCountryApplication ca WITH (NOLOCK) ON ca.AppId = old.AppId AND ca.InvId = @Id
		WHERE old.PaymentDate IS NULL AND old.AwardType In (SELECT AwardType FROM tblPatInventorAwardType WHERE BasedOn = 'Disclosure')

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
		SELECT new.[AppId], new.[InventorId], new.[Amount], new.[AwardType], new.[AwardDate], new.[CreatedBy], new.[UpdatedBy], new.[DateCreated], new.[LastUpdate], new.[AwardCriteriaId]
		FROM [tblPatInventorAppAward] old WITH (NOLOCK)
		RIGHT JOIN #DisclosureAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.AppId = new.AppId
		WHERE old.AppId IS NULL
	END
END
ELSE IF @System = 'DMS'
BEGIN
	IF @BasedOn = 'Submission'
	BEGIN
		--Submission Awards
		SELECT d.DMSId, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblDMSInventor] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblDMSInventor] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = aty.AwardType, AwardDate = d.SubmittedDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
		INTO #SubmissionAwards
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn = 'Submission'
		INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON @Id = d.DMSId AND d.SubmittedDate IS NOT NULL AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(d.ClientID AS VARCHAR(20)) + ',%')
		INNER JOIN (
			SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() OVER (
					PARTITION BY DMSId ORDER BY OrderOfEntry
					)
			FROM [tblDMSInventor] invtdms WITH (NOLOCK)
			LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID
			WHERE invt.EligibleForBasicAward = 1
			) AS invt ON d.DMSId = invt.DMSId
		WHERE d.SubmittedDate IS NOT NULL AND (ac.EffStartDate IS NULL OR d.SubmittedDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR d.SubmittedDate <= ac.EffEndDate) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblDMSInventor] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblDMSInventor] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END))

		--Delete old unpaid that should not award anymore
		DELETE old
		FROM tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT JOIN #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.DMSId = new.DMSId
		WHERE new.DMSId IS NULL AND old.PaymentDate IS NULL AND old.AwardCriteriaId IN (
				SELECT AwardCriteriaId
				FROM #SubmissionAwards
				) AND old.DMSId = @Id

		--Update old if amount or award date change
		UPDATE old
		SET Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate], UpdatedBy = @UserName, LastUpdate = @CurrentTime
		FROM tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT JOIN #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.DMSId = new.DMSId
		WHERE new.DMSId IS NOT NULL AND old.PaymentDate IS NULL AND (old.Amount <> new.Amount OR old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO tblPatInventorDMSAward ([DMSId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
		SELECT new.[DMSId], new.[InventorId], new.[Amount], new.[AwardType], new.[AwardDate], new.[CreatedBy], new.[UpdatedBy], new.[DateCreated], new.[LastUpdate], new.[AwardCriteriaId]
		FROM tblPatInventorDMSAward old WITH (NOLOCK)
		RIGHT JOIN #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.DMSId = new.DMSId
		WHERE old.DMSId IS NULL
	END

	IF @BasedOn = 'Recommendation'
	BEGIN
		--Submission Awards
		SELECT d.DMSId, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblDMSInventor] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblDMSInventor] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = aty.AwardType, AwardDate = d.RecommendationDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
		INTO #RecommendationAwards
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn = 'Recommendation'
		INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON @Id = d.DMSId AND d.RecommendationDate IS NOT NULL AND (ac.Recommendation IS NULL OR ac.Recommendation = d.Recommendation) AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(d.ClientID AS VARCHAR(20)) + ',%')
		INNER JOIN (
			SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() OVER (
					PARTITION BY DMSId ORDER BY OrderOfEntry
					)
			FROM [tblDMSInventor] invtdms WITH (NOLOCK)
			LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID
			WHERE invt.EligibleForBasicAward = 1
			) AS invt ON d.DMSId = invt.DMSId
		WHERE d.RecommendationDate IS NOT NULL AND (ac.EffStartDate IS NULL OR d.RecommendationDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR d.RecommendationDate <= ac.EffEndDate) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
					CASE WHEN (
								SELECT Count(invt2.InventorId)
								FROM [tblDMSInventor] invt2 WITH (NOLOCK)
								INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
								WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
								) <= ac.NoOfInventors THEN (
									SELECT Count(invt2.InventorId)
									FROM [tblDMSInventor] invt2 WITH (NOLOCK)
									INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
									WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
									) ELSE ac.NoOfInventors END
					), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END))

		--Delete old unpaid that should not award anymore
		DELETE old
		FROM tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT JOIN #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.DMSId = new.DMSId
		WHERE new.DMSId IS NULL AND old.PaymentDate IS NULL AND old.AwardCriteriaId IN (
				SELECT AwardCriteriaId
				FROM #RecommendationAwards
				) AND old.DMSId = @Id

		--Update old if amount or award date change
		UPDATE old
		SET Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate], UpdatedBy = @UserName, LastUpdate = @CurrentTime
		FROM tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT JOIN #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.DMSId = new.DMSId
		WHERE new.DMSId IS NOT NULL AND old.PaymentDate IS NULL AND (old.Amount <> new.Amount OR old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO tblPatInventorDMSAward ([DMSId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
		SELECT new.[DMSId], new.[InventorId], new.[Amount], new.[AwardType], new.[AwardDate], new.[CreatedBy], new.[UpdatedBy], new.[DateCreated], new.[LastUpdate], new.[AwardCriteriaId]
		FROM tblPatInventorDMSAward old WITH (NOLOCK)
		RIGHT JOIN #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId AND old.InventorId = new.InventorID AND old.DMSId = new.DMSId
		WHERE old.DMSId IS NULL
	END
END
go
/* ronald 20240301 end*/

/* jay 03/01/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-03-01'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 02/01/2024 end */