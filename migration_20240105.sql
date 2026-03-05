  /* ronald 20240102*/
  
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER VIEW [dbo].[vwPatIDSRelatedCasesUnion]
AS
	SELECT rc.RelatedCasesId, rc.AppId AS AppIDConnect, rc.AppId, rc.RelatedAppID, 
           ca.CaseNumber AS RelatedCaseNumber, ca.Country AS RelatedCountry, ca.SubCase AS RelatedSubCase, 
           ca.CaseType AS RelatedCaseType, rc.ActiveSwitch, 
           ca.AppNumber AS RelatedAppNumber, ca.FilDate AS RelatedFilDate, isnull(ca.PubNumber,'') AS RelatedPubNumber, 
           ca.PubDate AS RelatedPubDate, isnull(ca.PatNumber,'') AS RelatedPatNumber, ca.IssDate AS RelatedIssDate, 
           rc.MatchTypeUsed, rc.RelatedDateFiled, rc.ReferenceSrc, rc.ReferenceDate, 
           rc.ReliedUpon, 
           ISNULL(NULLIF (ca.PatNumber,''), ca.PubNumber) AS RelPatPubNo, ISNULL(ca.IssDate, 
           ca.PubDate) AS RelPatPubDate, ca.CaseType AS RelCaseType, rc.Remarks, 
           rc.DocURL, rc.DocTitle, rc.CreatedBy, rc.UpdatedBy, rc.DateCreated, 
           rc.LastUpdate, rc.tStamp, rc.ForeignDate,
		   rc.KindCode, rc.RefPages,rc.HasTranslation,ctry.CountryName as RelatedCountryName,
		   rc.RelatedFirstNamedInventor,rc.FileId,rc.DocFilePath,DataSource, rc.ExaminerDocDate,rc.CPCClass, rc.USClass,rc.DocFilePath as DocumentName
	FROM   tblPatIDSRelatedCases rc INNER JOIN
           tblPatCountryApplication ca ON rc.RelatedAppID = ca.AppId
		   Left Join tblPatCountry ctry on ctry.Country=ca.Country
	WHERE  rc.RelatedAppID <> 0  
	UNION
	
	SELECT rc.RelatedCasesId, rc.RelatedAppID AS AppIDConnect, rc.RelatedAppID as AppId, 
           ca.AppId AS RelatedAppID, ca.CaseNumber AS RelatedCaseNumber, ca.Country AS RelatedCountry, 
           ca.SubCase AS RelatedSubCase, ca.CaseType AS RelatedCaseType, rc.ActiveSwitch, 
           ca.AppNumber AS RelatedAppNumber, ca.FilDate AS RelatedFilDate, isnull(ca.PubNumber,'') AS RelatedPubNumber, 
           ca.PubDate AS RelatedPubDate, isnull(ca.PatNumber,'') AS RelatedPatNumber, ca.IssDate AS RelatedIssDate, 
		   Case When rc.MatchTypeUsed='Cited' then 'By' else 'Cited' end as MatchTypeUsed, rc.RelatedDateFiled, rc.ReferenceSrc, rc.ReferenceDate, rc.ReliedUpon, 
		   ISNULL(NULLIF (ca.PatNumber, ''), ca.PubNumber) AS RelPatPubNo, 
           ISNULL(ca.IssDate, ca.PubDate) AS RelPatPubDate, 
           ca.CaseType AS RelCaseType, rc.Remarks, 
		   rc.DocURL, rc.DocTitle, rc.CreatedBy, rc.UpdatedBy, rc.DateCreated, 
		   rc.LastUpdate, rc.tStamp, rc.ForeignDate,
		   rc.KindCode, rc.RefPages,rc.HasTranslation,ctry.CountryName as RelatedCountryName,
		   rc.RelatedFirstNamedInventor,rc.FileId,rc.DocFilePath,DataSource, rc.ExaminerDocDate,rc.CPCClass, rc.USClass,rc.DocFilePath as DocumentName
		   
	FROM   tblPatIDSRelatedCases rc INNER JOIN
           tblPatCountryApplication ca ON rc.AppId = ca.AppId
		   Left Join tblPatCountry ctry on ctry.Country=ca.Country
	WHERE  rc.RelatedAppID <> 0 

	UNION
	SELECT rc.RelatedCasesId, rc.AppId AS AppIDConnect, rc.AppId, isnull(rc.RelatedAppID,0) as RelatedAppID, 
           '' AS RelatedCaseNumber, isnull(rc.RelatedCountry,'') AS RelatedCountry, '' AS RelatedSubCase, 
		   '' AS RelatedCaseType, rc.ActiveSwitch, 
           rc.RelatedAppNumber, rc.RelatedFilDate, 
           isnull(rc.RelatedPubNumber,''), rc.RelatedPubDate, 
           isnull(rc.RelatedPatNumber,''), rc.RelatedIssDate, rc.MatchTypeUsed, 
           rc.RelatedDateFiled, rc.ReferenceSrc, rc.ReferenceDate, rc.ReliedUpon, 
           ISNULL(NULLIF (rc.RelatedPatNumber, ''), 
           rc.RelatedPubNumber) AS RelPatPubNo, ISNULL(rc.RelatedIssDate, rc.RelatedPubDate) AS RelPatPubDate, 
           '' AS RelCaseType, rc.Remarks, 
		   rc.DocURL, rc.DocTitle, rc.CreatedBy, rc.UpdatedBy, rc.DateCreated, 
		   rc.LastUpdate, rc.tStamp, rc.ForeignDate ,
		   rc.KindCode, rc.RefPages,rc.HasTranslation,ctry.CountryName as RelatedCountryName,
		   rc.RelatedFirstNamedInventor,rc.FileId,rc.DocFilePath,DataSource, rc.ExaminerDocDate,rc.CPCClass, rc.USClass,rc.DocFilePath as DocumentName

	FROM   tblPatIDSRelatedCases rc
		   Left Join tblPatCountry ctry on ctry.Country=rc.RelatedCountry
	WHERE  rc.RelatedAppID = 0 OR
           rc.RelatedAppID IS NULL

GO



IF not (EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = 'dbo' 
                 AND  TABLE_NAME = 'tblPatWorkflowActionParameter'))
BEGIN
	CREATE TABLE [dbo].[tblPatWorkflowActionParameter](
		[ActParamId] [int] IDENTITY(1,1) NOT NULL,
		[WrkId] [int] NOT NULL,
		[ActionDue] [nvarchar](60) NOT NULL,
		[Yr] [int] NOT NULL,
		[Mo] [int] NOT NULL,
		[Dy] [int] NOT NULL,
		[Indicator] [nvarchar](20) NOT NULL,
		[CreatedBy] [nvarchar](20) NULL,
		[UpdatedBy] [nvarchar](20) NULL,
		[DateCreated] [datetime2](7) NULL,
		[LastUpdate] [datetime2](7) NULL,
		[tStamp] [timestamp] NULL,
	 CONSTRAINT [PK_tblPatWorkflowActionParameter] PRIMARY KEY CLUSTERED 
	(
		[ActParamId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]


	ALTER TABLE [dbo].[tblPatWorkflowActionParameter] ADD  CONSTRAINT [DF_tblPatWorkflowActionParameter_Yr]  DEFAULT ((0)) FOR [Yr]
	ALTER TABLE [dbo].[tblPatWorkflowActionParameter] ADD  CONSTRAINT [DF_tblPatWorkflowActionParameter_Mo]  DEFAULT ((0)) FOR [Mo]
	ALTER TABLE [dbo].[tblPatWorkflowActionParameter] ADD  CONSTRAINT [DF_tblPatWorkflowActionParameter_Dy]  DEFAULT ((0)) FOR [Dy]
	ALTER TABLE [dbo].[tblPatWorkflowActionParameter] ADD  CONSTRAINT [DF_tblPatWorkflowActionParameter_Indicator]  DEFAULT (N'Due Date') FOR [Indicator]
	ALTER TABLE [dbo].[tblPatWorkflowActionParameter]  WITH CHECK ADD  CONSTRAINT [FK_tblPatWorkflowActionParameter_tblPatWorkflow_WrkId] FOREIGN KEY([WrkId])
	REFERENCES [dbo].[tblPatWorkflow] ([WrkId])
	ON DELETE CASCADE
	ALTER TABLE [dbo].[tblPatWorkflowActionParameter] CHECK CONSTRAINT [FK_tblPatWorkflowActionParameter_tblPatWorkflow_WrkId]
	ALTER TABLE [dbo].[tblPatWorkflowActionParameter]  WITH CHECK ADD  CONSTRAINT [FK_tblPatWorkflowActionParameter_tblPatIndicator_Indicator] FOREIGN KEY([Indicator])
	REFERENCES [dbo].[tblPatIndicator] ([Indicator])
	ON UPDATE CASCADE
	ALTER TABLE [dbo].[tblPatWorkflowActionParameter] CHECK CONSTRAINT [FK_tblPatWorkflowActionParameter_tblPatIndicator_Indicator]

END
go

/* ronald 20240102 end */


/* ty 20240103 */
IF OBJECT_ID('dbo.[DF_tblPatInvention_UseInventorRemuneration]', 'D') IS NULL
BEGIN
	ALTER TABLE [dbo].[tblPatInvention] ADD CONSTRAINT [DF_tblPatInvention_UseInventorRemuneration]  DEFAULT((0)) FOR [UseInventorRemuneration]
END
GO
/* ty 20240103 end */

/* ronald 20240105*/
IF not (EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = 'dbo' 
                 AND  TABLE_NAME = 'tblTmkWorkflowActionParameter'))
BEGIN
	CREATE TABLE [dbo].[tblTmkWorkflowActionParameter](
		[ActParamId] [int] IDENTITY(1,1) NOT NULL,
		[WrkId] [int] NOT NULL,
		[ActionDue] [nvarchar](60) NOT NULL,
		[Yr] [int] NOT NULL,
		[Mo] [int] NOT NULL,
		[Dy] [int] NOT NULL,
		[Indicator] [nvarchar](20) NOT NULL,
		[CreatedBy] [nvarchar](20) NULL,
		[UpdatedBy] [nvarchar](20) NULL,
		[DateCreated] [datetime2](7) NULL,
		[LastUpdate] [datetime2](7) NULL,
		[tStamp] [timestamp] NULL,
	 CONSTRAINT [PK_tblTmkWorkflowActionParameter] PRIMARY KEY CLUSTERED 
	(
		[ActParamId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]


	ALTER TABLE [dbo].[tblTmkWorkflowActionParameter] ADD  CONSTRAINT [DF_tblTmkWorkflowActionParameter_Yr]  DEFAULT ((0)) FOR [Yr]
	ALTER TABLE [dbo].[tblTmkWorkflowActionParameter] ADD  CONSTRAINT [DF_tblTmkWorkflowActionParameter_Mo]  DEFAULT ((0)) FOR [Mo]
	ALTER TABLE [dbo].[tblTmkWorkflowActionParameter] ADD  CONSTRAINT [DF_tblTmkWorkflowActionParameter_Dy]  DEFAULT ((0)) FOR [Dy]
	ALTER TABLE [dbo].[tblTmkWorkflowActionParameter] ADD  CONSTRAINT [DF_tblTmkWorkflowActionParameter_Indicator]  DEFAULT (N'Due Date') FOR [Indicator]
	ALTER TABLE [dbo].[tblTmkWorkflowActionParameter]  WITH CHECK ADD  CONSTRAINT [FK_tblTmkWorkflowActionParameter_tblTmkWorkflow_WrkId] FOREIGN KEY([WrkId])
	REFERENCES [dbo].[tblTmkWorkflow] ([WrkId])
	ON DELETE CASCADE
	ALTER TABLE [dbo].[tblTmkWorkflowActionParameter] CHECK CONSTRAINT [FK_tblTmkWorkflowActionParameter_tblTmkWorkflow_WrkId]
	ALTER TABLE [dbo].[tblTmkWorkflowActionParameter]  WITH CHECK ADD  CONSTRAINT [FK_tblTmkWorkflowActionParameter_tblTmkIndicator_Indicator] FOREIGN KEY([Indicator])
	REFERENCES [dbo].[tblTmkIndicator] ([Indicator])
	ON UPDATE CASCADE
	ALTER TABLE [dbo].[tblTmkWorkflowActionParameter] CHECK CONSTRAINT [FK_tblTmkWorkflowActionParameter_tblTmkIndicator_Indicator]

END
go


IF not (EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = 'dbo' 
                 AND  TABLE_NAME = 'tblGMWorkflowActionParameter'))
BEGIN
	CREATE TABLE [dbo].[tblGMWorkflowActionParameter](
		[ActParamId] [int] IDENTITY(1,1) NOT NULL,
		[WrkId] [int] NOT NULL,
		[ActionDue] [nvarchar](60) NOT NULL,
		[Yr] [int] NOT NULL,
		[Mo] [int] NOT NULL,
		[Dy] [int] NOT NULL,
		[Indicator] [nvarchar](20) NOT NULL,
		[CreatedBy] [nvarchar](20) NULL,
		[UpdatedBy] [nvarchar](20) NULL,
		[DateCreated] [datetime2](7) NULL,
		[LastUpdate] [datetime2](7) NULL,
		[tStamp] [timestamp] NULL,
	 CONSTRAINT [PK_tblGMWorkflowActionParameter] PRIMARY KEY CLUSTERED 
	(
		[ActParamId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]


	ALTER TABLE [dbo].[tblGMWorkflowActionParameter] ADD  CONSTRAINT [DF_tblGMWorkflowActionParameter_Yr]  DEFAULT ((0)) FOR [Yr]
	ALTER TABLE [dbo].[tblGMWorkflowActionParameter] ADD  CONSTRAINT [DF_tblGMWorkflowActionParameter_Mo]  DEFAULT ((0)) FOR [Mo]
	ALTER TABLE [dbo].[tblGMWorkflowActionParameter] ADD  CONSTRAINT [DF_tblGMWorkflowActionParameter_Dy]  DEFAULT ((0)) FOR [Dy]
	ALTER TABLE [dbo].[tblGMWorkflowActionParameter] ADD  CONSTRAINT [DF_tblGMWorkflowActionParameter_Indicator]  DEFAULT (N'Due Date') FOR [Indicator]
	ALTER TABLE [dbo].[tblGMWorkflowActionParameter]  WITH CHECK ADD  CONSTRAINT [FK_tblGMWorkflowActionParameter_tblGMWorkflow_WrkId] FOREIGN KEY([WrkId])
	REFERENCES [dbo].[tblGMWorkflow] ([WrkId])
	ON DELETE CASCADE
	ALTER TABLE [dbo].[tblGMWorkflowActionParameter] CHECK CONSTRAINT [FK_tblGMWorkflowActionParameter_tblGMWorkflow_WrkId]
	ALTER TABLE [dbo].[tblGMWorkflowActionParameter]  WITH CHECK ADD  CONSTRAINT [FK_tblGMWorkflowActionParameter_tblGMIndicator_Indicator] FOREIGN KEY([Indicator])
	REFERENCES [dbo].[tblGMIndicator] ([Indicator])
	ON UPDATE CASCADE
	ALTER TABLE [dbo].[tblGMWorkflowActionParameter] CHECK CONSTRAINT [FK_tblGMWorkflowActionParameter_tblGMIndicator_Indicator]

END
go

/* ronald 20240105 end */

/* Yi 20240104 */
--USE [SQL_R10v2]
--GO

--IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE ScreenName = 'Invention Action Due')
--INSERT INTO tblSysScreen(SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy)
--SELECT SystemType, FeatureType, REPLACE(REPLACE(REPLACE(ScreenCode, 'Act-', 'ActInv-'), 'Delegation-', 'Delegat-'), '-QEmail', '-QE'), REPLACE(ScreenName, 'Action', 'Invention Action'), 'yxia', 'yxia'
--FROM tblSysScreen
--WHERE SystemType = 'p' AND FeatureType IN ('let', 'QE') AND ScreenCode LIKE '%act-%'-- AND (ScreenName LIKE '%act%' OR ScreenName LIKE '%Due%')
--ORDER BY ScreenCode
--GO

--IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE ScreenName = 'Patent Invention Due Date')
--INSERT INTO tblSysScreen(SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy)
--SELECT SystemType, FeatureType, REPLACE(ScreenCode, 'Due-', 'DueInv-'), REPLACE(ScreenName, 'Due Date', 'Invention Due Date'), 'yxia', 'yxia'
--FROM tblSysScreen
--WHERE SystemType = 'p' AND FeatureType IN ('let', 'QE') AND ScreenCode LIKE '%Due-%'
--ORDER BY ScreenCode
--GO

If(NOT EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsInventionActionOn'))
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('PMS', 'IsInventionActionOn', 'no', 'yes/no? has invention level Action?')
END
GO

--DELETE FROM tblCPiMenuItems WHERE [Title] = 'Invention Action Due'
--DELETE FROM tblCPiMenuPages WHERE [Controller] = 'ActionDueInv'

IF NOT EXISTS (SELECT 1 FROM tblCPiMenuPages WHERE [Name] = 'Invention Action Due')
BEGIN
	DECLARE @PageId int = 0
	
	INSERT INTO tblCPiMenuPages ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES ('Invention Action Due', 'ActionDueInv', 'Index', '{"area":"Patent"}', 'CanAccessPatent')

	SELECT @PageId = SCOPE_IDENTITY()

	INSERT INTO tblCPiMenuItems (ParentId, [Title], [PageId], [Url], [SortOrder], [IsEnabled], [Policy], [OpenInNewWindow], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES ('9928AC7C-6840-4EAA-B118-E9EAB1C885F3', 'Invention Action Due', @PageId, null, (SELECT MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE ParentId = '9928AC7C-6840-4EAA-B118-E9EAB1C885F3'), 0, 'CanAccessPatent', null, 'yxia', 'yxia', GETDATE(), GETDATE())
END
GO

IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE ScreenName = 'Patent Invention Due Date')
BEGIN
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-DeDocket-QE', N'Invention DeDocket Instruction', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-Delegation', N'Invention Action Delegation', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-Delegat-Chg', N'Delegated Invention Action Changed', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-Delegat-Com', N'Delegated Invention Action Completed', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-Delegat-Del', N'Deleted Invention Action Delegation', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-Delegat-Reas', N'Reassigned Invention Action Delegation', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-Deleted-QE', N'Deleted Invention Action Due', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-DueDate-QE', N'Invention Action Due Date', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-Images-QE', N'Invention Action Documents', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'Let', N'ActInv-Letter', N'Patent Invention Action', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'QE', N'ActInv-QE', N'Invention Action Due', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.943' AS DateTime), CAST(N'2023-12-15T00:34:17.943' AS DateTime), NULL)
	INSERT [dbo].[tblSysScreen] ([SystemType], [FeatureType], [ScreenCode], [ScreenName], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [eSignature]) VALUES (N'P', N'Let', N'DueInv-Letter', N'Patent Invention Due Date', N'yxia', N'yxia', CAST(N'2023-12-15T00:34:17.953' AS DateTime), CAST(N'2023-12-15T00:34:17.953' AS DateTime), NULL)
END
GO


IF NOT EXISTS (SELECT 1 FROM tblAudTables WHERE TableName = 'tblPatActionDueInv')
INSERT INTO tblAudTables (TableName, DisplayName, SystemType, IsInAudit, IdentityField, ParentIdField, LogTable, PKeyExpr, CreatedBy)
VALUES('tblPatActionDueInv', 'PatActionDueInv', 'P', 0, 'ActId', NULL, 'PatAuditLog', NULL, 'CPi')
GO
IF NOT EXISTS (SELECT 1 FROM tblAudTables WHERE TableName = 'tblPatDueDateInv')
INSERT INTO tblAudTables (TableName, DisplayName, SystemType, IsInAudit, IdentityField, ParentIdField, LogTable, PKeyExpr, CreatedBy)
VALUES('tblPatDueDateInv', 'PatDueDateInv', 'P', 0, 'DDId', 'ActId', 'PatAuditLog', 'Select ActId As tmpId, ''CaseNumber~'' + [CaseNumber]  + ''|ActionType~'' + [ActionType] + ''|BaseDate~'' + cast([BaseDate] as varchar) As PKeyExpr From  tblPatActionDueInv', 'CPi')
GO
--DELETE FROM tblDocControlMatterTree WHERE RootSqlView = '_doc_root_pat_act_inv'
IF NOT EXISTS (SELECT 1 FROM tblDocControlMatterTree WHERE RootSqlView = '_doc_root_pat_act_inv')
INSERT INTO tblDocControlMatterTree ([SystemType]
      ,[ScreenCode]
      ,[ScreenName]
      ,[DataKey]
      ,[ParentScreenCode]
      ,[ParentLinkFields]
      ,[EntryOrder]
      ,[InUse]
      ,[RootSqlView]
      ,[SearchTabView]
      ,[SearchResultView]
      ,[DetailFolderAction]
      ,[DetailDocumentAction]
      ,[RootFolderAction]
      ,[CreatedBy]
      ,[UpdatedBy]
      ,[RootGroupSqlView])
VALUES ('PI', 'ActInv', 'Patent Invention Action', 'ActId', 'Inv', '', (SELECT MAX(EntryOrder) + 1 FROM [tblDocControlMatterTree]), 1, '_doc_root_pat_act_inv', '_SearchTabPatActInv', '_SearchResultsPatActInv', 'UserFolderDetail', 'UserDocumentDetail', 'PatActionInvDetail', 'yxia', 'yxia', '_doc_root_pat_act_inv_group')
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

DROP TABLE IF EXISTS [tblPatDueDateInvDelegationUtilLog]
GO

DROP TABLE IF EXISTS [tblPatDueDateInvDelegation]
GO

DROP TABLE IF EXISTS [tblPatDueDateInvTakenLog]
GO

DROP TABLE IF EXISTS [tblPatDueDateInvExtension]
GO

DROP TABLE IF EXISTS [tblPatDueDateInvDeDocket]
GO

DROP TABLE IF EXISTS [tblPatDueDateInv_Log]
GO

DROP TABLE IF EXISTS [tblPatDueDateInv]
GO

DROP TABLE IF EXISTS [tblPatActionDueInv]
GO

-----------------------------------------------------------------------------------------------------------------------------------------

CREATE TABLE [dbo].[tblPatActionDueInv](
	[ActId] [int] IDENTITY(1,1) NOT NULL,
	[InvId] [int] NOT NULL,
	[CaseNumber] [nvarchar](25) NOT NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[VerifyDate] [datetime2](7) NULL,
	[ComputerGenerated] [bit] NOT NULL,
	[IsElectronic] [bit] NULL,
	[ResponsibleID] [int] NULL,
	[Remarks] [nvarchar](max) NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
	[Source] [varchar](5) NULL,
	[IsOfficeAction] [bit] NOT NULL,
	[AutoDocketWorkflowStatus] [varchar](1) NULL,
	[DateVerified] [datetime2](7) NULL,
	[VerifiedBy] [nvarchar](20) NULL,
	[VerifierId] [nvarchar](450) NULL,
 CONSTRAINT [PK_tblPatActionDueInv] PRIMARY KEY CLUSTERED 
(
	[ActId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [IX_tblPatActionDueInv] UNIQUE NONCLUSTERED 
(
	[CaseNumber] ASC,
	[ActionType] ASC,
	[BaseDate] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [IX_tblPatActionDueInv_1] UNIQUE NONCLUSTERED 
(
	[InvId] ASC,
	[ActionType] ASC,
	[BaseDate] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatActionDueInv] ADD  CONSTRAINT [DF_tblPatActionDueInv_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblPatActionDueInv] ADD  CONSTRAINT [DF_tblPatActionDueInv_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblPatActionDueInv] ADD  DEFAULT ('') FOR [Source]
GO

ALTER TABLE [dbo].[tblPatActionDueInv] ADD  DEFAULT ((0)) FOR [IsOfficeAction]
GO

ALTER TABLE [dbo].[tblPatActionDueInv]  WITH CHECK ADD  CONSTRAINT [FK_tblPatActionDueInv_tblAttorney] FOREIGN KEY([ResponsibleID])
REFERENCES [dbo].[tblAttorney] ([AttorneyID])
GO

ALTER TABLE [dbo].[tblPatActionDueInv] CHECK CONSTRAINT [FK_tblPatActionDueInv_tblAttorney]
GO

ALTER TABLE [dbo].[tblPatActionDueInv]  WITH CHECK ADD  CONSTRAINT [FK_tblPatActionDueInv_tblPatInvention] FOREIGN KEY([InvId])
REFERENCES [dbo].[tblPatInvention] ([InvId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblPatActionDueInv] CHECK CONSTRAINT [FK_tblPatActionDueInv_tblPatInvention]
GO

ALTER TABLE [dbo].[tblPatActionDueInv]  WITH CHECK ADD  CONSTRAINT [FK_tblPatActionDueInv_tblPatInvention1] FOREIGN KEY([CaseNumber])
REFERENCES [dbo].[tblPatInvention] ([CaseNumber])
ON UPDATE CASCADE
GO

ALTER TABLE [dbo].[tblPatActionDueInv] CHECK CONSTRAINT [FK_tblPatActionDueInv_tblPatInvention1]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatDueDateInv](
	[DDId] [int] IDENTITY(1,1) NOT NULL,
	[ActId] [int] NOT NULL,
	[ActionDue] [nvarchar](60) NOT NULL,
	[DueDate] [datetime2](7) NOT NULL,
	[Indicator] [nvarchar](20) NOT NULL,
	[DateTaken] [datetime2](7) NULL,
	[Remarks] [nvarchar](max) NULL,
	[IsForVerify] [bit] NULL,
	[IsVerifyDate] [smalldatetime] NULL,
	[JobId_EPDS] [int] NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
	[Source] [varchar](5) NULL,
	[AttorneyID] [int] NULL,
	[MarkedTakenBy] [nvarchar](20) NULL,
 CONSTRAINT [PK_tblPatDueDateInv] PRIMARY KEY CLUSTERED 
(
	[DDId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [IX_tblPatDueDateInv] UNIQUE NONCLUSTERED 
(
	[ActId] ASC,
	[ActionDue] ASC,
	[DueDate] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ADD  CONSTRAINT [DF_tblPatDueDateInv_Indicator]  DEFAULT ('Due Date') FOR [Indicator]
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ADD  CONSTRAINT [DF_tblPatDueDateInv_IsForVerify]  DEFAULT ((0)) FOR [IsForVerify]
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ADD  CONSTRAINT [DF_tblPatDueDateInv_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ADD  CONSTRAINT [DF_tblPatDueDateInv_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ADD  DEFAULT ('') FOR [Source]
GO

ALTER TABLE [dbo].[tblPatDueDateInv]  WITH NOCHECK ADD  CONSTRAINT [FK_tblPatDueDateInv_tblPatActionDueInv] FOREIGN KEY([ActId])
REFERENCES [dbo].[tblPatActionDueInv] ([ActId])
ON UPDATE CASCADE
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblPatDueDateInv] CHECK CONSTRAINT [FK_tblPatDueDateInv_tblPatActionDueInv]
GO

ALTER TABLE [dbo].[tblPatDueDateInv]  WITH NOCHECK ADD  CONSTRAINT [FK_tblPatDueDateInv_tblPatIndicator] FOREIGN KEY([Indicator])
REFERENCES [dbo].[tblPatIndicator] ([Indicator])
ON UPDATE CASCADE
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   TRIGGER [dbo].[tblPatActionDueInv_Log_Delete] ON [dbo].[tblPatActionDueInv]
   FOR Delete
   NOT FOR REPLICATION AS

Begin
    Declare @DeletedBy varchar(100)
    Set @DeletedBy = cast(SESSION_CONTEXT(N'UserName') as varchar)

	if isnull(@DeletedBy,'')=''
	   Set @DeletedBy=dbo.fnGetUser();

   Insert Into tblDeleteLog(SystemType,DataKey,DataKeyValue,DeletedBy,DateDeleted,Record)
       Select 'PI' as SystemType,'ActId' as DataKey,d.ActId as DataKeyValue,@DeletedBy, getdate() as DateDeleted,
      (Select * From deleted j Where j.ActId=d.ActId For Json auto) as Record From deleted d

End 
GO

ALTER TABLE [dbo].[tblPatActionDueInv] ENABLE TRIGGER [tblPatActionDueInv_Log_Delete]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER [dbo].[tblPatActionDueInv_Audit_Delete] ON [dbo].[tblPatActionDueInv]
   AFTER Delete
   NOT FOR REPLICATION AS

Begin
   -- generated by procAudBuildTrigger (R9) on Dec  2 2023 12:27AM

   Declare
      @audTableId int,
      @audIdentityField varchar(50),
      @audLogTable varchar(50),
      @Column_Name varchar(50),
      @IsInPKey bit,
      @IsInAudit bit,
      @PKeyValue varchar(Max) = '',
      @PKeyExpr varchar(max),
      @ParentIdField varchar(50),
      @UpdatedFields varchar(Max) = '',
      @OldValues varchar(Max) = '',
      @FieldType varchar(20),
      @audParamOK bit,
      @bit int,
      @char int,
      @sql varchar(Max)

   Set NoCount On
   -- check if audit param ok, EXIT if not ok
   Exec dbo.procAudParamCheck 'tblPatActionDueInv', @audParamOK Output, @audTableId Output, @audIdentityField Output, @audLogTable Output, 
                              @ParentIdField Output, @PKeyExpr Output
   If @audParamOK = 0
      Return
   -- dump deleted values to local tmptables
   Drop Table If Exists #tmpOldData
   Select * INTO #tmpOldData FROM deleted
   -- then, derive the values for the audit log table, building only from the fields in vwAudFields
   -- use a cursor to process proper fields
   Declare table_cursor Cursor Local Fast_Forward For
            Select FieldName, FieldType, IsInAudit, IsInPKey
               From dbo.vwAudFields
                  Where TableName = 'tblPatActionDueInv' AND (IsInAudit <> 0 OR IsInPKey <> 0)

   Open table_Cursor
   -- fetch first record
   Fetch Next From table_cursor Into @Column_Name, @FieldType, @IsInAudit, @IsInPkey

   While @@fetch_status = 0 Begin
      -- check if column is set for audit and it was updated ...
      If @IsInAudit <> 0 Begin
      -- build the expression for it to be added to the audit log table fields
         Set @UpdatedFields = @UpdatedFields + '|' + @Column_Name
         Set @OldValues = @OldValues + '+ ''|'' + ' + dbo.fnAudConcatField ('#tmpOldData', @Column_Name, @FieldType) + ' '
      End
      -- check if column is specified as part of the primary key ...
      If @IsInPKey <> 0
         -- build the expression for it to be added to the audit log table PKey field
         Set @PKeyValue = @PKeyValue + '+ ''|' + @Column_Name + '~'' + '
                           + dbo.fnAudConcatField ('#tmpOldData', @Column_Name, @FieldType) + ' '
      -- fetch next record
      Fetch Next From table_cursor Into @Column_Name, @FieldType, @IsInAudit, @IsInPkey
   End
   -- close and deallocate cursor
   Close table_cursor
   DeAllocate table_cursor

   -- clean up the derived value strings
   Set @UpdatedFields = '''' + substring(@UpdatedFields, 2, Len(@UpdatedFields)) + ''''
   Set @OldValues = substring(@OldValues, 9, Len(@OldValues))

   -- log to the audit trail table
   If @PKeyExpr = '' Begin
      Set @PKeyValue = '''' + substring(@PKeyValue, 5, Len(@PKeyValue))
      Set @sql = 'INSERT INTO ' + @audLogTable + ' ( TableId, TranxType, PKey, UpdatedFields, OldValues, UserName )'
                     + 'SELECT ' +  CAST(@audTableId AS varchar(10)) + ', ''del'', '
                              + @PkeyValue + ', ' + @UpdatedFields + ', ' + @OldValues + 
                              + ', ''' + IsNull(Cast(session_context(N'UserName') as nvarchar),'') + ''' '
                     + 'FROM #tmpOldData'
   End
   Else Begin
      Set @PkeyExpr = Replace(@PKeyExpr, '@IdentityField', '#tmpOldData.' + @audIdentityField )
      Set @sql = 'INSERT INTO ' + @audLogTable + ' ( TableID, TranxType, PKey, UpdatedFields, OldValues, UserName ) '
                     + 'SELECT ' +  CAST(@audTableId AS varchar(10)) + ', ''del'', '
                              + 'tmp.PKeyExpr + ' + @PkeyValue + ', ' + @UpdatedFields + ', ' + @OldValues + 
                              + ', ''' + IsNull(Cast(session_context(N'UserName') as nvarchar),'') + ''' '
                     + 'FROM #tmpOldData Inner Join (' + @PKeyExpr + ') As tmp On #tmpOldData.' + @ParentIdField + ' = tmp.tmpId;'
   End
   Exec (@sql)
   Drop Table If Exists #tmpOldData
End -- end of audit
GO

ALTER TABLE [dbo].[tblPatActionDueInv] ENABLE TRIGGER [tblPatActionDueInv_Audit_Delete]
GO
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER [dbo].[tblPatActionDueInv_Audit_Update] ON [dbo].[tblPatActionDueInv]
   AFTER Update
   NOT FOR REPLICATION AS

Begin
   -- generated by procAudBuildTrigger (R9) on Dec  2 2023 12:27AM

   Declare
      @audTableId int, 
      @audIdentityField varchar(50), 
      @audLogTable varchar(50), 
      @audParamOK bit, 
      @Column_Name varchar(50), 
      @Ordinal_Position int, 
      @IsInAudit bit, 
      @IsInPKey bit, 
      @PKeyValue varchar(Max) = '', 
      @PKeyExpr varchar(max), 
      @ParentIdField varchar(50), 
      @UpdatedFields varchar(Max) = '',  
      @OldValues varchar(Max) = '', 
      @NewValues varchar(Max) = '', 
      @FieldType varchar(20), 
      @bit int, 
      @char int, 
      @sql varchar(Max) 
   Set NoCount On 

   -- check if audit param ok, EXIT if not ok
   Exec dbo.procAudParamCheck 'tblPatActionDueInv', @audParamOK Output, @audTableId Output, @audIdentityField Output, @audLogTable Output, 
                                    @ParentIdField Output, @PKeyExpr Output
   If @audParamOK = 0
      Return

   -- dump deleted & inserted values to local tmptables
   Drop Table If Exists #tmpOldData
   Drop Table If Exists #tmpNewData

   Select * Into #tmpOldData FROM deleted
   Select * Into #tmpNewData FROM inserted

   -- then, derive the values for the audit log table, building only from the fields in vwAudFields
   -- use a cursor to process proper fields
   Declare table_cursor Cursor Local Fast_Forward For
	       Select FieldName, COLUMNPROPERTY(OBJECT_ID(TABLE_SCHEMA + '.' + TABLE_NAME),COLUMN_NAME, 'ColumnID') AS Ordinal_Position, FieldType, IsInAudit, IsInPKey
	         From Information_Schema.Columns Inner Join dbo.vwAudFields ON TABLE_NAME = TableName AND COLUMN_NAME = FieldName
               Where TableName = 'tblPatActionDueInv' AND (IsInAudit <> 0 OR IsInPKey <> 0)
                  Order By Ordinal_Position

   Open table_Cursor
   Fetch Next From table_cursor Into @Column_Name, @Ordinal_Position, @FieldType, @IsInAudit, @IsInPkey					-- fetch first record

   While @@fetch_status = 0 Begin
      -- log column if it is set for audit and if it was updated ...
      If @IsInAudit <> 0 Begin
         -- get proper position of the column updated flag (a bit) in the Columns_Updated bitarray
         Set @bit = (@Ordinal_Position - 1 )% 8 + 1
         Set @bit = power(2,@bit - 1)
         Set @char = ((@Ordinal_Position - 1) / 8) + 1
         If substring(Columns_Updated(),@char, 1) & @bit > 0 Begin
            -- build the expression for it to be added to the audit log table fields
            Set @UpdatedFields = @UpdatedFields + '|' + @Column_Name
            Set @OldValues = @OldValues + '+ ''|'' + ' + dbo.fnAudConcatField ('#tmpOldData', @Column_Name, @FieldType) + ' '
            Set @NewValues = @NewValues + '+ ''|'' + ' + dbo.fnAudConcatField ('#tmpNewData', @Column_Name, @FieldType) + ' '
         End
      End 
      -- check if column is specified as part of the primary key ...
      If @IsInPKey <> 0
         -- build the expression for it to be added to the audit log table PKey field
         Set @PKeyValue = @PKeyValue + '+ ''|' + @Column_Name + '~'' + '
                              + dbo.fnAudConcatField ('#tmpNewData', @Column_Name, @FieldType) + ' '

		-- fetch next record
		Fetch Next From table_cursor INTO @Column_Name, @Ordinal_Position, @FieldType, @IsInAudit, @IsInPkey
   End

   -- close and deallocate cursor
   Close table_cursor
   Deallocate table_cursor

   -- clean up the derived value strings
   Set @UpdatedFields = '''' + substring(@UpdatedFields, 2, Len(@UpdatedFields)) + ''''
   Set @OldValues = substring(@OldValues, 9, Len(@OldValues))
   Set @NewValues = substring(@NewValues, 9, Len(@NewValues))

   -- check if there are updates to monitored columns!
   If @NewValues <> '' Begin
      -- log to the audit trail table
      If @PKeyExpr = '' Begin
         Set @PKeyValue = '' + substring(@PKeyValue, 5, Len(@PKeyValue))
         Set @sql = 'INSERT INTO ' + @audLogTable + ' ( TableID, TranxType, PKey, UpdatedFields, OldValues, NewValues, UserName ) '
                     + 'SELECT ' +  CAST(@audTableId AS varchar(10)) + ', ''upd'', '
                           + '''' + @PkeyValue + ', ' + @UpdatedFields + ', ' + @OldValues + ', ' + @NewValues 
                              + ', ''' + IsNull(Cast(session_context(N'UserName') as nvarchar),'') + ''' '
                              + 'FROM #tmpOldData Inner Join #tmpNewData On #tmpOldData.' + @audIdentityField + ' = #tmpNewData.' + @audIdentityField + ';'
      End
      Else Begin
         Set @PkeyExpr = Replace(@PKeyExpr, '@IdentityField', '#tmpOldData.' + @audIdentityField )
         Set @sql = 'INSERT INTO ' + @audLogTable + ' ( TableId, TranxType, PKey, UpdatedFields, OldValues, NewValues, UserName ) '
                     + 'SELECT ' +  CAST(@audTableId AS varchar(10)) + ', ''upd'', '
                           + 'tmp.PKeyExpr + ' + @PkeyValue + ', ' + @UpdatedFields + ', ' + @OldValues + ' ' + ', ' + @NewValues
                              + ', ''' + IsNull(Cast(session_context(N'UserName') as nvarchar),'') + ''' '
                              + 'FROM #tmpOldData Inner Join #tmpNewData On #tmpOldData.' + @audIdentityField + ' = #tmpNewData.' + @audIdentityField + 
										' Inner Join (' + @PKeyExpr + ') As tmp On #tmpOldData.' + @ParentIdField + ' = tmp.tmpId;'
      End

      -- insert into _tmp(data) values (@sql)
      Exec (@sql)
   End

   Drop Table If Exists #tmpOldData
   Drop Table If Exists #tmpNewData

End	-- end of audit trail
GO

ALTER TABLE [dbo].[tblPatActionDueInv] ENABLE TRIGGER [tblPatActionDueInv_Audit_Update]
GO




ALTER TABLE [dbo].[tblPatDueDateInv] CHECK CONSTRAINT [FK_tblPatDueDateInv_tblPatIndicator]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER   TRIGGER [dbo].[tblPatDueDateInv_U_Trig]
ON [dbo].[tblPatDueDateInv]
FOR UPDATE AS

Set NoCount On
Insert Into tblPatDueDateInv_Log ( DDId, Instruction, CreatedBy, DateCreated )
Select i.DDId, i.Remarks, i.UpdatedBy, getdate() From inserted i Inner Join deleted d on d.DDId=i.DDId
Where IsNull(i.Remarks,'') <> IsNull(d.Remarks,'')

Update dd Set dd.MarkedTakenBy = i.UpdatedBy From tblPatDueDateInv dd Inner Join inserted i on i.DDId=dd.DDId 
Inner Join deleted d on d.DDId=i.DDId Where isnull(i.DateTaken,'1/1/1900') <> isnull(d.DateTaken,'1/1/1900')

Insert Into tblPatDueDateInvTakenLog(DDId,DateTaken,EnteredBy,DateEntered)
Select 	i.DDId,i.DateTaken,i.UpdatedBy,getdate() From deleted d Inner Join inserted i on i.DDId=d.DDId Where isnull(i.DateTaken,'1/1/1900') <> isnull(d.DateTaken,'1/1/1900')
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ENABLE TRIGGER [tblPatDueDateInv_U_Trig]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER [dbo].[tblPatDueDateInv_Audit_Update] ON [dbo].[tblPatDueDateInv]
   AFTER Update
   NOT FOR REPLICATION AS

Begin
   -- generated by procAudBuildTrigger (R9) on Dec  2 2023 12:27AM

   Declare
      @audTableId int, 
      @audIdentityField varchar(50), 
      @audLogTable varchar(50), 
      @audParamOK bit, 
      @Column_Name varchar(50), 
      @Ordinal_Position int, 
      @IsInAudit bit, 
      @IsInPKey bit, 
      @PKeyValue varchar(Max) = '', 
      @PKeyExpr varchar(max), 
      @ParentIdField varchar(50), 
      @UpdatedFields varchar(Max) = '',  
      @OldValues varchar(Max) = '', 
      @NewValues varchar(Max) = '', 
      @FieldType varchar(20), 
      @bit int, 
      @char int, 
      @sql varchar(Max) 
   Set NoCount On 

   -- check if audit param ok, EXIT if not ok
   Exec dbo.procAudParamCheck 'tblPatDueDateInv', @audParamOK Output, @audTableId Output, @audIdentityField Output, @audLogTable Output, 
                                    @ParentIdField Output, @PKeyExpr Output
   If @audParamOK = 0
      Return

   -- dump deleted & inserted values to local tmptables
   Drop Table If Exists #tmpOldData
   Drop Table If Exists #tmpNewData

   Select * Into #tmpOldData FROM deleted
   Select * Into #tmpNewData FROM inserted

   -- then, derive the values for the audit log table, building only from the fields in vwAudFields
   -- use a cursor to process proper fields
   Declare table_cursor Cursor Local Fast_Forward For
	       Select FieldName, COLUMNPROPERTY(OBJECT_ID(TABLE_SCHEMA + '.' + TABLE_NAME),COLUMN_NAME, 'ColumnID') AS Ordinal_Position, FieldType, IsInAudit, IsInPKey
	         From Information_Schema.Columns Inner Join dbo.vwAudFields ON TABLE_NAME = TableName AND COLUMN_NAME = FieldName
               Where TableName = 'tblPatDueDateInv' AND (IsInAudit <> 0 OR IsInPKey <> 0)
                  Order By Ordinal_Position

   Open table_Cursor
   Fetch Next From table_cursor Into @Column_Name, @Ordinal_Position, @FieldType, @IsInAudit, @IsInPkey					-- fetch first record

   While @@fetch_status = 0 Begin
      -- log column if it is set for audit and if it was updated ...
      If @IsInAudit <> 0 Begin
         -- get proper position of the column updated flag (a bit) in the Columns_Updated bitarray
         Set @bit = (@Ordinal_Position - 1 )% 8 + 1
         Set @bit = power(2,@bit - 1)
         Set @char = ((@Ordinal_Position - 1) / 8) + 1
         If substring(Columns_Updated(),@char, 1) & @bit > 0 Begin
            -- build the expression for it to be added to the audit log table fields
            Set @UpdatedFields = @UpdatedFields + '|' + @Column_Name
            Set @OldValues = @OldValues + '+ ''|'' + ' + dbo.fnAudConcatField ('#tmpOldData', @Column_Name, @FieldType) + ' '
            Set @NewValues = @NewValues + '+ ''|'' + ' + dbo.fnAudConcatField ('#tmpNewData', @Column_Name, @FieldType) + ' '
         End
      End 
      -- check if column is specified as part of the primary key ...
      If @IsInPKey <> 0
         -- build the expression for it to be added to the audit log table PKey field
         Set @PKeyValue = @PKeyValue + '+ ''|' + @Column_Name + '~'' + '
                              + dbo.fnAudConcatField ('#tmpNewData', @Column_Name, @FieldType) + ' '

		-- fetch next record
		Fetch Next From table_cursor INTO @Column_Name, @Ordinal_Position, @FieldType, @IsInAudit, @IsInPkey
   End

   -- close and deallocate cursor
   Close table_cursor
   Deallocate table_cursor

   -- clean up the derived value strings
   Set @UpdatedFields = '''' + substring(@UpdatedFields, 2, Len(@UpdatedFields)) + ''''
   Set @OldValues = substring(@OldValues, 9, Len(@OldValues))
   Set @NewValues = substring(@NewValues, 9, Len(@NewValues))

   -- check if there are updates to monitored columns!
   If @NewValues <> '' Begin
      -- log to the audit trail table
      If @PKeyExpr = '' Begin
         Set @PKeyValue = '' + substring(@PKeyValue, 5, Len(@PKeyValue))
         Set @sql = 'INSERT INTO ' + @audLogTable + ' ( TableID, TranxType, PKey, UpdatedFields, OldValues, NewValues, UserName ) '
                     + 'SELECT ' +  CAST(@audTableId AS varchar(10)) + ', ''upd'', '
                           + '''' + @PkeyValue + ', ' + @UpdatedFields + ', ' + @OldValues + ', ' + @NewValues 
                              + ', ''' + IsNull(Cast(session_context(N'UserName') as nvarchar),'') + ''' '
                              + 'FROM #tmpOldData Inner Join #tmpNewData On #tmpOldData.' + @audIdentityField + ' = #tmpNewData.' + @audIdentityField + ';'
      End
      Else Begin
         Set @PkeyExpr = Replace(@PKeyExpr, '@IdentityField', '#tmpOldData.' + @audIdentityField )
         Set @sql = 'INSERT INTO ' + @audLogTable + ' ( TableId, TranxType, PKey, UpdatedFields, OldValues, NewValues, UserName ) '
                     + 'SELECT ' +  CAST(@audTableId AS varchar(10)) + ', ''upd'', '
                           + 'tmp.PKeyExpr + ' + @PkeyValue + ', ' + @UpdatedFields + ', ' + @OldValues + ' ' + ', ' + @NewValues
                              + ', ''' + IsNull(Cast(session_context(N'UserName') as nvarchar),'') + ''' '
                              + 'FROM #tmpOldData Inner Join #tmpNewData On #tmpOldData.' + @audIdentityField + ' = #tmpNewData.' + @audIdentityField + 
										' Inner Join (' + @PKeyExpr + ') As tmp On #tmpOldData.' + @ParentIdField + ' = tmp.tmpId;'
      End

      -- insert into _tmp(data) values (@sql)
      Exec (@sql)
   End

   Drop Table If Exists #tmpOldData
   Drop Table If Exists #tmpNewData

End	-- end of audit trail
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ENABLE TRIGGER [tblPatDueDateInv_Audit_Update]
GO
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER [dbo].[tblPatDueDateInv_Audit_Delete] ON [dbo].[tblPatDueDateInv]
   AFTER Delete
   NOT FOR REPLICATION AS

Begin
   -- generated by procAudBuildTrigger (R9) on Dec  2 2023 12:27AM

   Declare
      @audTableId int,
      @audIdentityField varchar(50),
      @audLogTable varchar(50),
      @Column_Name varchar(50),
      @IsInPKey bit,
      @IsInAudit bit,
      @PKeyValue varchar(Max) = '',
      @PKeyExpr varchar(max),
      @ParentIdField varchar(50),
      @UpdatedFields varchar(Max) = '',
      @OldValues varchar(Max) = '',
      @FieldType varchar(20),
      @audParamOK bit,
      @bit int,
      @char int,
      @sql varchar(Max)

   Set NoCount On
   -- check if audit param ok, EXIT if not ok
   Exec dbo.procAudParamCheck 'tblPatDueDateInv', @audParamOK Output, @audTableId Output, @audIdentityField Output, @audLogTable Output, 
                              @ParentIdField Output, @PKeyExpr Output
   If @audParamOK = 0
      Return
   -- dump deleted values to local tmptables
   Drop Table If Exists #tmpOldData
   Select * INTO #tmpOldData FROM deleted
   -- then, derive the values for the audit log table, building only from the fields in vwAudFields
   -- use a cursor to process proper fields
   Declare table_cursor Cursor Local Fast_Forward For
            Select FieldName, FieldType, IsInAudit, IsInPKey
               From dbo.vwAudFields
                  Where TableName = 'tblPatDueDateInv' AND (IsInAudit <> 0 OR IsInPKey <> 0)

   Open table_Cursor
   -- fetch first record
   Fetch Next From table_cursor Into @Column_Name, @FieldType, @IsInAudit, @IsInPkey

   While @@fetch_status = 0 Begin
      -- check if column is set for audit and it was updated ...
      If @IsInAudit <> 0 Begin
      -- build the expression for it to be added to the audit log table fields
         Set @UpdatedFields = @UpdatedFields + '|' + @Column_Name
         Set @OldValues = @OldValues + '+ ''|'' + ' + dbo.fnAudConcatField ('#tmpOldData', @Column_Name, @FieldType) + ' '
      End
      -- check if column is specified as part of the primary key ...
      If @IsInPKey <> 0
         -- build the expression for it to be added to the audit log table PKey field
         Set @PKeyValue = @PKeyValue + '+ ''|' + @Column_Name + '~'' + '
                           + dbo.fnAudConcatField ('#tmpOldData', @Column_Name, @FieldType) + ' '
      -- fetch next record
      Fetch Next From table_cursor Into @Column_Name, @FieldType, @IsInAudit, @IsInPkey
   End
   -- close and deallocate cursor
   Close table_cursor
   DeAllocate table_cursor

   -- clean up the derived value strings
   Set @UpdatedFields = '''' + substring(@UpdatedFields, 2, Len(@UpdatedFields)) + ''''
   Set @OldValues = substring(@OldValues, 9, Len(@OldValues))

   -- log to the audit trail table
   If @PKeyExpr = '' Begin
      Set @PKeyValue = '''' + substring(@PKeyValue, 5, Len(@PKeyValue))
      Set @sql = 'INSERT INTO ' + @audLogTable + ' ( TableId, TranxType, PKey, UpdatedFields, OldValues, UserName )'
                     + 'SELECT ' +  CAST(@audTableId AS varchar(10)) + ', ''del'', '
                              + @PkeyValue + ', ' + @UpdatedFields + ', ' + @OldValues + 
                              + ', ''' + IsNull(Cast(session_context(N'UserName') as nvarchar),'') + ''' '
                     + 'FROM #tmpOldData'
   End
   Else Begin
      Set @PkeyExpr = Replace(@PKeyExpr, '@IdentityField', '#tmpOldData.' + @audIdentityField )
      Set @sql = 'INSERT INTO ' + @audLogTable + ' ( TableID, TranxType, PKey, UpdatedFields, OldValues, UserName ) '
                     + 'SELECT ' +  CAST(@audTableId AS varchar(10)) + ', ''del'', '
                              + 'tmp.PKeyExpr + ' + @PkeyValue + ', ' + @UpdatedFields + ', ' + @OldValues + 
                              + ', ''' + IsNull(Cast(session_context(N'UserName') as nvarchar),'') + ''' '
                     + 'FROM #tmpOldData Inner Join (' + @PKeyExpr + ') As tmp On #tmpOldData.' + @ParentIdField + ' = tmp.tmpId;'
   End
   Exec (@sql)
   Drop Table If Exists #tmpOldData
End -- end of audit
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ENABLE TRIGGER [tblPatDueDateInv_Audit_Delete]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatDueDateInvDelegation](
	[DelegationId] [int] IDENTITY(1,1) NOT NULL,
	[ActId] [int] NULL,
	[DDId] [int] NULL,
	[GroupId] [int] NULL,
	[UserId] [nvarchar](450) NULL,
	[NotificationSent] [int] NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblPatDueDateInvDelegation] PRIMARY KEY CLUSTERED 
(
	[DelegationId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UC_tblPatDueDateInvDelegation] UNIQUE NONCLUSTERED 
(
	[ActId] ASC,
	[DDId] ASC,
	[GroupId] ASC,
	[UserId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatDueDateInvDelegation] ADD  CONSTRAINT [DF_tblPatDueDateInvDelegation_NotificationSent]  DEFAULT ((0)) FOR [NotificationSent]
GO

ALTER TABLE [dbo].[tblPatDueDateInvDelegation] ADD  CONSTRAINT [DF_tblPatDueDateInvDelegation_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblPatDueDateInvDelegation] ADD  CONSTRAINT [DF_tblPatDueDateInvDelegation_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER   TRIGGER [dbo].[tblPatDueDateInvDelegation_Log_Delete] ON [dbo].[tblPatDueDateInvDelegation]
   FOR Delete
   NOT FOR REPLICATION AS
Begin
    Declare @DeletedBy varchar(100)
    Set @DeletedBy = cast(SESSION_CONTEXT(N'UserName') as varchar)

	if isnull(@DeletedBy,'')=''
	   Set @DeletedBy=dbo.fnGetUser();

   Insert Into tblDeleteLog(SystemType,DataKey,DataKeyValue,DeletedBy,DateDeleted,Record)
       Select 'PI' as SystemType,'DelegationId' as DataKey,d.DelegationId as DataKeyValue,@DeletedBy, getdate() as DateDeleted,
       (Select * From deleted j Where j.DelegationId=d.DelegationId For Json auto) as Record From deleted d
	   Where Not Exists(Select 1 From tblDeleteLog l Where l.SystemType='PI' and l.DataKey='DelegationId' and l.DataKeyValue=d.DelegationId)
End 
GO

ALTER TABLE [dbo].[tblPatDueDateInvDelegation] ENABLE TRIGGER [tblPatDueDateInvDelegation_Log_Delete]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   TRIGGER [dbo].[tblPatDueDateInv_Log_Delete] ON [dbo].[tblPatDueDateInv]
   FOR Delete
   NOT FOR REPLICATION AS

Begin
    Declare @DeletedBy varchar(100)
    Set @DeletedBy = cast(SESSION_CONTEXT(N'UserName') as varchar)

	if isnull(@DeletedBy,'')=''
	   Set @DeletedBy=dbo.fnGetUser();

   Insert Into tblDeleteLog(SystemType,DataKey,DataKeyValue,DeletedBy,DateDeleted,Record)
       Select 'PI' as SystemType,'DDId' as DataKey,d.DDId as DataKeyValue,@DeletedBy, getdate() as DateDeleted,
      (Select * From deleted j Where j.DDId=d.DDId For Json auto) as Record From deleted d

   --delegation
   Insert Into tblDeleteLog(SystemType,DataKey,DataKeyValue,DeletedBy,DateDeleted,Record)
       Select 'PI' as SystemType,'DelegationId' as DataKey,j2.DelegationId as DataKeyValue,@DeletedBy, getdate() as DateDeleted,
	   (
	      Select dddLog.* From 
		  (Select a.ActId as ParentActId, a.InvId as ParentId,j.* From tblPatDueDateInvDelegation j  Inner Join deleted dd on dd.DDId=j.DDId Inner Join tblPatActionDueInv a on a.ActId=dd.ActId) dddLog
		  For Json auto
	   ) as Record From deleted d1 Inner Join tblPatDueDateInvDelegation j2 on d1.DDId=j2.DDId

   Delete ddd From tblPatDueDateInvDelegation ddd Inner Join deleted d on d.DDId=ddd.DDId
End 
GO

ALTER TABLE [dbo].[tblPatDueDateInv] ENABLE TRIGGER [tblPatDueDateInv_Log_Delete]
GO



SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatDueDateInvDelegationUtilLog](
	[LogId] [int] IDENTITY(1,1) NOT NULL,
	[UpdateMode] [char](1) NULL,
	[DelegationId] [int] NULL,
	[ActId] [int] NULL,
	[DDId] [int] NULL,
	[GroupId] [int] NULL,
	[UserId] [nvarchar](450) NULL,
	[NotificationSent] [int] NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblPatDueDateInvDelegationUtilLog] PRIMARY KEY CLUSTERED 
(
	[LogId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatDueDateInv_Log](
	[LogId] [int] IDENTITY(1,1) NOT NULL,
	[DDId] [int] NOT NULL,
	[Instruction] [nvarchar](max) NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblPatDueDateInv_Log] PRIMARY KEY CLUSTERED 
(
	[LogId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatDueDateInv_Log] ADD  CONSTRAINT [DF_tblPatDueDateInv_Log_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblPatDueDateInv_Log]  WITH CHECK ADD  CONSTRAINT [FK_tblPatDueDateInv_Log_tblPatDueDateInv] FOREIGN KEY([DDId])
REFERENCES [dbo].[tblPatDueDateInv] ([DDId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblPatDueDateInv_Log] CHECK CONSTRAINT [FK_tblPatDueDateInv_Log_tblPatDueDateInv]
GO


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatDueDateInvDeDocket](
	[DeDocketId] [int] IDENTITY(1,1) NOT NULL,
	[DDId] [int] NOT NULL,
	[Instruction] [nvarchar](45) NULL,
	[Remarks] [nvarchar](max) NULL,
	[InstructedBy] [nvarchar](20) NULL,
	[InstructionDate] [datetime2](7) NULL,
	[InstructionCompleted] [bit] NULL,
	[CompletedBy] [nvarchar](20) NULL,
	[CompletedDate] [datetime2](7) NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
	[DocFile] [nvarchar](255) NULL,
	[FileId] [int] NULL,
	[DriveItemId] [nvarchar](255) NULL,
 CONSTRAINT [PK_tblPatDueDateInvDeDocket] PRIMARY KEY CLUSTERED 
(
	[DeDocketId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatDueDateInvDeDocket] ADD  CONSTRAINT [DF__tblPatDueDateInvDeDocket__Instruction]  DEFAULT ((0)) FOR [InstructionCompleted]
GO

ALTER TABLE [dbo].[tblPatDueDateInvDeDocket]  WITH CHECK ADD  CONSTRAINT [FK_tblPatDueDateInvDeDocket_tblDeDocketInstruction] FOREIGN KEY([Instruction])
REFERENCES [dbo].[tblDeDocketInstruction] ([Instruction])
ON UPDATE CASCADE
GO

ALTER TABLE [dbo].[tblPatDueDateInvDeDocket] CHECK CONSTRAINT [FK_tblPatDueDateInvDeDocket_tblDeDocketInstruction]
GO

ALTER TABLE [dbo].[tblPatDueDateInvDeDocket]  WITH CHECK ADD  CONSTRAINT [FK_tblPatDueDateInvDeDocket_tblPatDueDateInv] FOREIGN KEY([DDId])
REFERENCES [dbo].[tblPatDueDateInv] ([DDId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblPatDueDateInvDeDocket] CHECK CONSTRAINT [FK_tblPatDueDateInvDeDocket_tblPatDueDateInv]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatDueDateInvExtension](
	[ExtensionId] [int] IDENTITY(1,1) NOT NULL,
	[DDId] [int] NOT NULL,
	[ExtendDay] [int] NULL,
	[ExtendWeek] [int] NULL,
	[ExtendMonth] [int] NULL,
	[RepeatInterval] [int] NULL,
	[RepeatRecurrence] [nvarchar](1) NULL,
	[RepeatOnDay] [int] NULL,
	[StopIndicator] [nvarchar](1) NULL,
	[StopDate] [datetime2](7) NULL,
	[StopAfterCount] [int] NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
	[NewDueDate] [datetime2](7) NULL,
	[LastDueDate] [datetime2](7) NULL,
	[NextRunDate] [datetime2](7) NULL,
	[LastRunDate] [datetime2](7) NULL,
	[StartDate] [datetime2](7) NULL,
	[IsEnabled] [bit] NULL,
	[OccurenceCount] [int] NULL,
 CONSTRAINT [PK_tblPatDueDateInvExtension] PRIMARY KEY CLUSTERED 
(
	[ExtensionId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatDueDateInvExtension] ADD  DEFAULT ((1)) FOR [IsEnabled]
GO

ALTER TABLE [dbo].[tblPatDueDateInvExtension]  WITH CHECK ADD  CONSTRAINT [FK_tblPatDueDateInvExtension_tblPatDueDateInv] FOREIGN KEY([DDId])
REFERENCES [dbo].[tblPatDueDateInv] ([DDId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblPatDueDateInvExtension] CHECK CONSTRAINT [FK_tblPatDueDateInvExtension_tblPatDueDateInv]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatDueDateInvTakenLog](
	[LogId] [int] IDENTITY(1,1) NOT NULL,
	[DDId] [int] NOT NULL,
	[DateTaken] [datetime2](7) NULL,
	[EnteredBy] [nvarchar](256) NOT NULL,
	[DateEntered] [datetime2](7) NOT NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblPatDueDateInvTakenLog] PRIMARY KEY CLUSTERED 
(
	[LogId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatDueDateInvTakenLog]  WITH CHECK ADD  CONSTRAINT [FK_tblPatDueDateInvTakenLog_tblPatDueDateInv] FOREIGN KEY([DDId])
REFERENCES [dbo].[tblPatDueDateInv] ([DDId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblPatDueDateInvTakenLog] CHECK CONSTRAINT [FK_tblPatDueDateInvTakenLog_tblPatDueDateInv]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[vwPatInvDeDocketOutstanding]
As 
Select DeDocketId
      ,DDId
      ,Instruction
      ,Remarks as DeDocketRemarks
      ,InstructedBy
      ,InstructionDate
      ,InstructionCompleted
      ,CompletedBy
      ,CompletedDate
	  ,DocFile
	  ,FileId
	  ,DriveItemId
	  ,CreatedBy
	  ,UpdatedBy
	  ,DateCreated
	  ,LastUpdate
	  ,tStamp
  From tblPatDueDateInvDeDocket Where InstructionCompleted=0 Or InstructionCompleted is Null
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER     PROCEDURE [dbo].[procPatInvDelegatedTask](
    @Action int,
	@Ids as TVP_ActionDueDate readonly,
	@DelegationId int=0
) AS

Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

If (@Action=1)
	Select ddd.DelegationId As Value  From tblPatDueDateInv dd With (NoLock) Inner Join @IDs tmp on tmp.ID=dd.DDId 
	Inner Join tblPatDueDateInvDelegation ddd With (NoLock) On ddd.DDId=dd.DDId Where dd.DateTaken is null

Else If (@Action=2)
	Select ddd.DelegationId As Value  From tblPatActionDueInv act With (NoLock) Inner Join tblPatDueDateInv dd With (NoLock) 
	On act.ActId=dd.ActId
	Inner Join @IDs tmp on tmp.ID=act.ActId
	Inner Join tblPatDueDateInvDelegation ddd With (NoLock) On ddd.DDId=dd.DDId Where dd.DateTaken is null	

Else If (@Action=3)
Begin
	Select DataKeyValue as DelegationId, ddd.* Into #deletedDdd From tblDeleteLog d cross apply
	openjson(d.record)
					  With(ActId int '$.ActId',
					  DDId int '$.DDId',
					  GroupId int '$.GroupId',
					  UserId nvarchar(450) '$.UserId',
					  CreatedBy nvarchar(20) '$.CreatedBy'
					  ) as ddd
	Where SystemType='PI' and DataKey='DelegationId' and DataKeyValue=@DelegationId
	
    --deleted and then readded, no need to notify
	Delete d4 from #deletedDdd d4 Where Exists(Select 1 From tblPatDueDateInvDelegation d3 Where d3.ActId is not null and  d3.ActId=d4.ActId and  isnull(d3.GroupId,0)=isnull(d4.GroupId,0) and isnull(d3.UserId,'')=isnull(d4.UserId,''))
	Delete d4 from #deletedDdd d4 Where Exists(Select 1 From tblPatDueDateInvDelegation d3 Where d3.DDId is not null and  d3.DDId=d4.DDId and  isnull(d3.GroupId,0)=isnull(d4.GroupId,0) and isnull(d3.UserId,'')=isnull(d4.UserId,''))

	Select Distinct DelegationId,AssignedBy,AssignedTo,FirstName,LastName From
                                (Select ddd.DelegationId,ddd.CreatedBy as AssignedBy,u.Email as AssignedTo,u.FirstName,u.LastName From tblCPiGroups g 
								    Inner Join tblCPiUserGroups ug on g.Id=ug.GroupId Inner Join tblCPIUsers u on u.Id=ug.UserId 
								    Inner Join #deletedDdd ddd on ddd.GroupId=ug.GroupId 
									Union
                                 Select ddd.DelegationId,ddd.CreatedBy as AssignedBy,u.Email as AssignedTo,u.FirstName,u.LastName From  tblCPIUsers u  Inner Join 
								 #deletedDdd ddd on ddd.UserId=u.Id
                                ) t 
End
Else If (@Action=4)
	Select ddd.DelegationId As Value  From tblPatDueDateInv dd With (NoLock) Inner Join @IDs tmp on tmp.ID=dd.DDId 
	Inner Join tblPatDueDateInvDelegation ddd With (NoLock) On ddd.DDId=dd.DDId Where dd.DateTaken is null and dd.DueDate <> tmp.DueDate

Else If (@Action=5)
	Select ddd.DelegationId As Value  From tblPatDueDateInv dd With (NoLock) Inner Join @IDs tmp on tmp.ID=dd.DDId 
	Inner Join tblPatDueDateInvDelegation ddd With (NoLock) On ddd.DDId=dd.DDId 
	
GO

--[procWebPatInvCostTrackingPrintScreen]
--[procPatInvCopy]
--[_doc_root_pat_cost_inv]
--[_doc_root_pat_cost_inv_group]
--tblDocControlMatterTree
--let, tblLetDataSource
------------------------------------------
DELETE FROM tblQEMain
WHERE DataSourceID IN (SELECT DataSourceID FROM
tblQEDataSource WHERE ViewName LIKE 'vwQE_Pat_Action%Inv%')
GO
DELETE FROM tblQEDataSource WHERE ViewName LIKE 'vwQE_Pat_Action%Inv%'
GO
IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE ViewName = 'vwQE_Pat_ActionDueInv')
INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy)
VALUES ('P', 'Invention Action Due', 'vwQE_Pat_ActionDueInv', 'vwPatImageActInv', 'ActId', 'ActionType, BaseDate', 1, 'yxia', 'yxia')
GO

IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE ViewName = 'vwQE_Pat_ActionDueDateInv')
INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy)
VALUES ('P', 'Invention Action Due Date', 'vwQE_Pat_ActionDueDateInv', 'vwPatImageActInv', 'ActId', 'ActionDue,DueDate', 1, 'yxia', 'yxia')
GO

IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE ViewName = 'vwQE_Pat_ActionInvImages')
INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy)
VALUES ('P', 'Invention Action Documents', 'vwQE_Pat_ActionInvImages', 'vwPatImageActInv', 'DocId', 'UserFileName', 1, 'yxia', 'yxia')
GO

IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE ViewName = 'vwQE_Pat_ActionDueInvDeleted')
INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy)
VALUES ('P', 'Deleted Invention Action Due', 'vwQE_Pat_ActionDueInvDeleted', 'vwPatImageActInv', 'ActId', '', 1, 'yxia', 'yxia')
GO

IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE ViewName = 'vwQE_Pat_ActionDueDateInvDedocket')
INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy)
VALUES ('P', 'Invention Due Date Dedocket', 'vwQE_Pat_ActionDueDateInvDedocket', 'vwPatImageActInv', 'ActId', 'ActionDue,DueDate', 1, 'yxia', 'yxia')
GO

IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE ViewName = 'vwQE_Pat_ActionDueDateInvDelegation')
INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy)
VALUES ('P', 'Invention Action Delegation', 'vwQE_Pat_ActionDueDateInvDelegation', 'vwPatImageActInv', 'ActId', 'ActionDue,DueDate', 1, 'yxia', 'yxia')
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

  ALTER     Function [dbo].[fnQEGetDetails] (@Type varchar(25) = '', @Id Int, @Delim varchar(5) = '')
Returns nvarchar (max) AS

BEGIN
	
	Declare @retval nvarchar(max), @header varchar(max), @footer varchar(100)
	Declare @tdBeg varchar(500), @tdBegDate varchar(500), @tdBegNum varchar(500), @tdEnd varchar(10)
	
	If @Delim = '' Set @Delim = '; '
	Set @retval = '' 
	
	-- NOTE: Labels and some values (dates, decimals) must be localized so be careful here
	Set @header = '<table style="border:1px solid silver;border-collapse:collapse;" cellspacing="2" cellpadding="2">' 
	Set @footer = '</table>'
	Set @tdBeg = '<td style="white-space: nowrap; border:1px solid silver; font-size: 12px">'
	Set @tdBegDate = '<td data-type="qe-date" style="white-space: nowrap; border:1px solid silver; font-size: 12px">'
    Set @tdBegNum = '<td data-type="qe-num" style="white-space: nowrap; border:1px solid silver; font-size: 12px">'
	Set @tdEnd = '</td>'

	
	----------------------------------------------------------------------------------------------------
	--															P A T E N T
	----------------------------------------------------------------------------------------------------
	If @Type = 'PatKWord'
		Select @retval += @Delim + Keyword
				From tblPatKeyword kword WITH (NoLock)
				Where kword.InvId = @Id Order By Keyword
				
	Else If @Type = 'PatProduct' Begin
		Select @retval += @Delim + pdt.ProductName
				From tblPatProduct patpdt WITH (NoLock)
				Left Join tblPrdProduct pdt WITH (NoLock) on patpdt.ProductId = pdt.ProductId
				Where patpdt.AppId = @Id Order By ProductName
	End	

	Else If @Type = 'PatPrio' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Country' + @tdEnd +
								@tdBeg + 'Case Type' + @tdEnd +
								@tdBeg + 'Application No.' + @tdEnd +
								@tdBeg + 'Filing Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(Country,'') + @tdEnd + 
								@tdBeg + IsNull(CaseType,'') + @tdEnd + 
								@tdBeg + IsNull(AppNumber,'') + @tdEnd + 
								@tdBegDate + Case When FilDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), FilDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatPriority prio WITH (NoLock)
				Where prio.InvId = @Id Order By FilDate
	End
	
	Else If @Type = 'CtryApp' Begin
	    Declare @FamilyNumberOn bit=0
		Declare @FamilyNumber varchar(25)
		Declare @LabelCaseNumber varchar(50)

		Select @LabelCaseNumber = OptionValue from tblPubOptions where Optionkey='PMS' and OptionSubKey = 'LabelCaseNumber'
		Set @header += 
							'<thead><tr>' +
								@tdBeg + @LabelCaseNumber + @tdEnd +
								@tdBeg + 'Country' + @tdEnd +
								@tdBeg + 'Sub Case' + @tdEnd +
								@tdBeg + 'Case Type' + @tdEnd +
								@tdBeg + 'Status' + @tdEnd +
								@tdBeg + 'Application No.' + @tdEnd +
								@tdBeg + 'Filing Date' + @tdEnd +
								@tdBeg + 'Patent No.' + @tdEnd +
								@tdBeg + 'Issue Date' + @tdEnd +
						  '</tr></thead>'

        
		If Exists(select * from tblPubOptions where OptionKey = 'PMS' and OptionSubKey = 'IsFamilyNumberOn' and OptionValue = 'yes')
		Begin
			Select @FamilyNumber = FamilyNumber from tblPatInvention where InvId = @Id
			Set @FamilyNumberOn=1
			Set @FamilyNumber=isnull(@FamilyNumber,'')
		End
		Select @retval += 
							'<tr>' + 
							    @tdBeg + ca.CaseNumber + @tdEnd + 
								@tdBeg + ca.Country + @tdEnd + 
								@tdBeg + IsNull(ca.SubCase,'') + @tdEnd + 
								@tdBeg + IsNull(ca.CaseType,'') + @tdEnd + 
								@tdBeg + IsNull(ca.ApplicationStatus,'') + @tdEnd + 
								@tdBeg + IsNull(ca.AppNumber,'') + @tdEnd + 
								@tdBegDate + Case When ca.FilDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), ca.FilDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(ca.PatNumber,'') + @tdEnd + 
								@tdBegDate + Case When ca.IssDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), ca.IssDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatCountryApplication ca Inner Join tblPatInvention inv on inv.InvId=ca.InvId
				Where (ca.InvId = @Id or (@FamilyNumberOn=1 and @FamilyNumber > '' and inv.FamilyNumber=@FamilyNumber)) Order By Country, Subcase
	End
	
	Else If @Type = 'PatDesCtry'
		Select @retVal += @Delim + IsNull(DesCountry,'') + ' ' + IsNull(DesCaseType,'')
				From tblPatDesignatedCountry desctry Where AppId = @Id -- Order By DesignatedCountry, DesCaseType

	Else If @Type = 'InvInvtr'
		Select @retval += @Delim + tblPatInventor.Inventor 
				From dbo.tblPatInventor  WITH (NoLock) Inner Join tblPatInventorInv invtr  WITH (NoLock) 
							ON tblPatInventor.InventorId = invtr.InventorId
				Where invtr.InvId = @Id 
				Order By invtr.OrderOfEntry

	Else If @Type = 'AppInvtr'
		Select @retval += @Delim + tblPatInventor.Inventor 
				From dbo.tblPatInventor  WITH (NoLock) Inner Join tblPatInventorApp invtr  WITH (NoLock) 
							ON tblPatInventor.InventorId = invtr.InventorId
				Where invtr.AppId = @Id 
				Order By invtr.OrderOfEntry	
	
	Else If @Type = 'AppOwner'
		Select @retval += @Delim + tblOwner.OwnerName
				From dbo.tblOwner  WITH (NoLock) Inner Join tblPatOwnerApp owr  WITH (NoLock) 
							ON tblOwner.OwnerID = owr.OwnerID
				Where owr.AppId = @Id 
				Order By owr.OrderOfEntry	

    Else If @Type = 'InvOwner'
		Select @retval += @Delim + tblOwner.OwnerName
				From dbo.tblOwner  WITH (NoLock) Inner Join tblPatOwnerInv owr  WITH (NoLock) 
							ON tblOwner.OwnerID = owr.OwnerID
				Where owr.InvId = @Id 
				Order By owr.OrderOfEntry	

	Else If @Type = 'TmkOwner'
		Select @retval += @Delim + tblOwner.OwnerName
				From dbo.tblOwner  WITH (NoLock) Inner Join tblTmkOwner owr  WITH (NoLock) 
							ON tblOwner.OwnerID = owr.OwnerID
				Where owr.TmkId = @Id 
				Order By owr.OrderOfEntry	

	Else If @Type = 'PatInvImage' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Image Title' + @tdEnd +
								@tdBeg + 'URL' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(doc.DocName,'') + @tdEnd + 
								@tdBeg + Case When doc.FileId IS NULL Then IsNull(DocUrl,'') ELSE '' END + @tdEnd + 
								@tdBegDate + Case When f.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), f.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
		From tblDocDocument doc WITH (NOLOCK) INNER JOIN
             tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId Where folder.DataKey = 'InvId' and folder.DataKeyValue=@ID
	End
	
	Else If @Type = 'PatAppImage' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Image Title' + @tdEnd +
								@tdBeg + 'URL' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(doc.DocName,'') + @tdEnd + 
								@tdBeg + Case When doc.FileId IS NULL Then IsNull(DocUrl,'') ELSE '' END + @tdEnd + 
								@tdBegDate + Case When f.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), f.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
		From tblDocDocument doc WITH (NOLOCK) INNER JOIN
             tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId Where folder.DataKey = 'AppId' and folder.DataKeyValue=@ID


	End
	
	Else If @Type = 'PatCost' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Invoice Date' + @tdEnd +
								@tdBeg + 'Invoice No.' + @tdEnd +
								@tdBeg + 'Amount' + @tdEnd +
								@tdBeg + 'Currency' + @tdEnd +
								@tdBeg + 'Payment Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBegDate + Case When InvoiceDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), InvoiceDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(InvoiceNumber,'') + @tdEnd + 
								@tdBegNum + Cast(IsNull(InvoiceAmount,0) * ISNULL(ExchangeRate, 1.0) as varchar(20)) + @tdEnd + 
								@tdBeg + IsNull(CurrencyType,'') + @tdEnd + 
								@tdBegDate + Case When PayDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), PayDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatCostTracking cost With (NoLock)
				Where cost.AppId = @Id Order By InvoiceDate
	End
	
	Else If @Type = 'PatAssign' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'From' + @tdEnd +
								@tdBeg + 'To' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
								@tdBeg + 'Reel' + @tdEnd +
								@tdBeg + 'Frame' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(AssignmentFrom,'') + @tdEnd + 
								@tdBeg + IsNull(AssignmentTo,'') + @tdEnd + 
								@tdBegDate + Case When AssignmentDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), AssignmentDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Reel,'') + @tdEnd + 
								@tdBeg + IsNull(Frame,'') + @tdEnd + 
							'</tr>'
				From tblPatAssignmentHistory assign With (NoLock)
				Where assign.AppId = @Id Order By AssignmentDate
	End
	
	--Else If @Type = 'PatAction' Begin
	--	Set @header += 
	--						'<tr>' +
	--							@tdBeg + 'Action' + @tdEnd +
	--							@tdBeg + 'Due Date' + @tdEnd +
	--							@tdBeg + 'Indicator' + @tdEnd +
	--							@tdBeg + 'Date Taken' + @tdEnd +
	--							@tdBeg + 'Responsible' + @tdEnd +
	--						'</tr>'
	--	Select @retval += 
	--						'<tr>' + 
	--							@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
	--							@tdBeg + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
	--							@tdBeg + IsNull(Indicator,'') + @tdEnd + 
	--							@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
	--							@tdBeg + IsNull(act.Responsible,'') + @tdEnd + 
	--						'</tr>'
	--			From tblPatActionDue AS act With(NoLock) Inner Join tblPatDueDate AS due With(NoLock) ON act.ActId = due.ActId
	--			Where act.AppId = @Id Order By due.DueDate
	--End
	
	Else If @Type = 'PatActionAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatDueDate AS due With(NoLock) 
				INNER JOIN tblPatActionDue AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.AppId = @Id Order By due.DueDate
	End

	Else If @Type = 'PatActionActInv' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatDueDateInv AS due With(NoLock) 
				INNER JOIN tblPatActionDueInv AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.InvId = @Id Order By due.DueDate
	End

	Else If @Type = 'ActionPatAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatDueDate AS due With(NoLock) 
				INNER JOIN tblPatActionDue AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'ActionPatActInv' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatDueDateInv AS due With(NoLock) 
				INNER JOIN tblPatActionDueInv AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'PatOutstandingAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatDueDate AS due With(NoLock)
				INNER JOIN tblPatActionDue AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.AppId = @Id 
					AND due.DateTaken IS NULL
				Order by due.DueDate
				--Where due.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'PatOutstandingActInv' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblPatDueDateInv AS due With(NoLock)
				INNER JOIN tblPatActionDueInv AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.InvId = @Id 
					AND due.DateTaken IS NULL
				Order by due.DueDate
				--Where due.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'PatNextAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				FROM tblPatActionDue AS ad WITH (NOLOCK) INNER JOIN
                      tblPatDueDate AS dd WITH (NOLOCK) ON ad.ActId = dd.ActId INNER JOIN
                          (SELECT     ad1.AppID, MIN(dd1.DueDate) AS UpcomingDueDate
                            FROM          tblPatActionDue AS ad1 WITH (NOLOCK) INNER JOIN
                                                   tblPatDueDate AS dd1 ON ad1.ActId = dd1.ActId
                            WHERE      (dd1.DateTaken IS NULL) AND (dd1.Indicator <> 'reminder' AND 
                                                   dd1.DueDate >= (CONVERT(datetime, CONVERT(char(10), getdate(), 101))))
                            GROUP BY ad1.AppID) tmpPatUpcomingDueDate ON ad.AppId = tmpPatUpcomingDueDate.AppID AND dd.DueDate = tmpPatUpcomingDueDate.UpcomingDueDate
				WHERE (dd.DateTaken IS NULL) AND ad.AppId = @Id
				Order by dd.DueDate
				--Where due.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'PatNextActInv' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				FROM tblPatActionDueInv AS ad WITH (NOLOCK) INNER JOIN
                      tblPatDueDateInv AS dd WITH (NOLOCK) ON ad.ActId = dd.ActId INNER JOIN
                          (SELECT     ad1.InvId, MIN(dd1.DueDate) AS UpcomingDueDate
                            FROM          tblPatActionDueInv AS ad1 WITH (NOLOCK) INNER JOIN
                                                   tblPatDueDateInv AS dd1 ON ad1.ActId = dd1.ActId
                            WHERE      (dd1.DateTaken IS NULL) AND (dd1.Indicator <> 'reminder' AND 
                                                   dd1.DueDate >= (CONVERT(datetime, CONVERT(char(10), getdate(), 101))))
                            GROUP BY ad1.InvId) tmpPatUpcomingDueDate ON ad.InvId = tmpPatUpcomingDueDate.InvId AND dd.DueDate = tmpPatUpcomingDueDate.UpcomingDueDate
				WHERE (dd.DateTaken IS NULL) AND ad.InvId = @Id
				Order by dd.DueDate
				--Where due.ActId = @Id Order By due.DueDate
	End
	
	Else If @Type = 'RemunerationYearly' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Year' + @tdEnd +
								@tdBeg + 'Amount' + @tdEnd +
								@tdBeg + 'Paid Date' + @tdEnd +
								@tdBeg + 'Remarks' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(Cast([Year] as varchar(20)), '') + @tdEnd + 
								@tdBegNum + Cast(IsNull(Amount,0) as varchar(20)) + @tdEnd + 
								@tdBegDate + Case When PaidDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), PaidDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + Remarks + @tdEnd + 
							'</tr>'
				FROM (
				SELECT [Year], Amount, PaidDate, Remarks = db.Remarks
				From tblPatInventorInv invti WITH(NOLOCK) INNER JOIN
				tblPatIRDistribution db WITH(NOLOCK) ON invti.InventorInvID = db.InventorInvID
				Where db.InventorInvID = @Id AND db.Remarks IS NOT NULL
				UNION
				SELECT [Year], Amount, PaidDate, Remarks = ''
				From tblPatInventorInv invti WITH(NOLOCK) INNER JOIN
				tblPatIRDistribution db WITH(NOLOCK) ON invti.InventorInvID = db.InventorInvID
				Where db.InventorInvID = @Id AND db.Remarks IS NULL
				) AS temp Order By [Year]
	End

	Else If @Type = 'PatSearch' Begin
		Set @header += 
							'<thead style="background-color:#8a9197; font-weight:bold"><tr>' +
								@tdBeg + 'Title' + @tdEnd +
								@tdBeg + 'Country' + @tdEnd +
								@tdBeg + 'Application No.' + @tdEnd +
								@tdBeg + 'Filing Date' + @tdEnd +
								@tdBeg + 'Owners' + @tdEnd +
								@tdBeg + 'Inventors' + @tdEnd +
						  '</tr></thead>'
		Select @retval += 
							'<tr' + case when Seq % 2 = 0 then ' style="background-color:#e5eef4;"' else '' end + '>' + 
								@tdBeg + Title + @tdEnd + 
								@tdBeg + Country + @tdEnd + 
								@tdBeg + AppnoOrig + @tdEnd + 
								@tdBeg + AppDate + @tdEnd + 
								@tdBeg + Owners + @tdEnd + 
								@tdBeg + Inventors + @tdEnd + 
							'</tr>'
        From 
		(
		Select top 100 *, Row_Number() Over (Order By Title) AS Seq From tblPatSearchNotifyLog l cross apply openjson(l.NewEntries) 
			With (
			  Title nvarchar(1000) '$.Title',
			  Country nvarchar(5) '$.Country',
			  AppnoOrig nvarchar(20) '$.AppnoOrig',
			  AppDate nvarchar(50) '$.AppDate',
			  Owners nvarchar(1000) '$.Owners',
			  Inventors nvarchar(1000) '$.Inventors'
			)
		as new Where SearchId=@Id
		) t1
	End


	----------------------------------------------------------------------------------------------------
	--												INVENTION DISCLOSURE
	----------------------------------------------------------------------------------------------------
	Else If @Type = 'DMSKWord'
		Select @retval += @Delim + Keyword
				From tblDMSKeyword kword WITH (NoLock)
				Where kword.DMSId = @Id Order By Keyword

	Else If @Type = 'DMSInvtr'
		Select @retval += @Delim + tblPatInventor.Inventor 
				From dbo.tblPatInventor  WITH (NoLock) Inner Join tblDMSInventor invtr  WITH (NoLock) 
							ON tblPatInventor.InventorId = invtr.InventorId
				Where invtr.DMSId = @Id 
				Order By invtr.OrderOfEntry

	Else If @Type = 'DMSReviewer' Begin
		Declare @ReviewerEntityType nvarchar(1) 
		Select @ReviewerEntityType = OptionValue From tblPubOptions Where OptionKey = 'DMS' And OptionSubKey = 'ReviewerEntityType'
		If @ReviewerEntityType = '1' Begin
			Select @retval += @Delim + clcon.ContactName
					From dbo.tblDMSDisclosure disc WITH (NoLock) 
						Inner Join tblClient cl WITH (NoLock) ON cl.ClientID = disc.ClientID					
						Inner Join tblDMSEntityReviewer clrev WITH (NoLock) ON cl.ClientID = clrev.EntityId AND clrev.EntityType = 1
						Inner Join tblContactPerson clcon WITH (NoLock) ON clrev.ReviewerId = clcon.ContactID AND clrev.ReviewerType = 6
					Where disc.DMSId = @Id 
					Order By clrev.OrderOfEntry
			Select @retval += @Delim + clinvtr.Inventor
					From dbo.tblDMSDisclosure disc WITH (NoLock) 
						Inner Join tblClient cl WITH (NoLock) ON cl.ClientID = disc.ClientID					
						Inner Join tblDMSEntityReviewer clrev WITH (NoLock) ON cl.ClientID = clrev.EntityId AND clrev.EntityType = 1						
						Inner Join tblPatInventor clinvtr WITH (NoLock) ON clrev.ReviewerId = clinvtr.InventorID AND clrev.ReviewerType = 5
					Where disc.DMSId = @Id 
					Order By clrev.OrderOfEntry
		End
		Else If @ReviewerEntityType = '3' Begin
			Select @retval += @Delim + owcon.ContactName
					From dbo.tblDMSDisclosure disc WITH (NoLock) 
						Inner Join tblOwner ow WITH (NoLock) ON ow.OwnerID = disc.OwnerID
						Inner Join tblDMSEntityReviewer owrev WITH (NoLock) ON ow.OwnerID = owrev.EntityId AND owrev.EntityType = 1
						Inner Join tblContactPerson owcon WITH (NoLock) ON owrev.ReviewerId = owcon.ContactID AND owrev.ReviewerType = 6
					Where disc.DMSId = @Id 
					Order By owrev.OrderOfEntry
			Select @retval += @Delim + owinvtr.Inventor
					From dbo.tblDMSDisclosure disc WITH (NoLock) 
						Inner Join tblOwner ow WITH (NoLock) ON ow.OwnerID = disc.OwnerID
						Inner Join tblDMSEntityReviewer owrev WITH (NoLock) ON ow.OwnerID = owrev.EntityId AND owrev.EntityType = 1
						Inner Join tblPatInventor owinvtr WITH (NoLock) ON owrev.ReviewerId = owinvtr.InventorID AND owrev.ReviewerType = 5
					Where disc.DMSId = @Id 
					Order By owrev.OrderOfEntry
		End
	End
	
	Else If @Type = 'DMSImage' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Image Title' + @tdEnd +
								@tdBeg + 'URL' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(doc.DocName,'') + @tdEnd + 
								@tdBeg + Case When doc.FileId IS NULL Then IsNull(DocUrl,'') ELSE '' END + @tdEnd + 
								@tdBegDate + Case When f.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), f.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
		From tblDocDocument doc WITH (NOLOCK) INNER JOIN
             tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId Where folder.DataKey = 'DMSId' and folder.DataKeyValue=@ID
	End
	
	Else If @Type = 'DMSActionAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblDMSDueDate AS due With(NoLock) 
				INNER JOIN tblDMSActionDue AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.DMSId = @Id Order By due.DueDate
	End

	Else If @Type = 'DMSDiscussion' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Discussion' + @tdEnd +
								@tdBeg + 'Recommendation' + @tdEnd +
								@tdBeg + 'Created By' + @tdEnd +
								@tdBeg + 'Date Created' + @tdEnd +
							'</tr></thead>'
		Select TOP 1 @retval += 
							'<tr>' + 
								@tdBeg + IsNull(CAST(disc.DiscussionMsg AS VARCHAR),'') + @tdEnd + 
								@tdBeg + IsNull(disc.Recommendation,'') + @tdEnd + 
								@tdBeg + IsNull(usr.FirstName,'') + ' ' + IsNull(usr.LastName,'') + @tdEnd + 
								@tdBegDate + Case When disc.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), disc.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd +
							'</tr>'
				From tblDMSDiscussion AS disc With(NoLock) 
				Left Join tblCPiUsers AS usr With(NoLock) On disc.UserId = usr.Id
				Where disc.DMSId = @Id Order By disc.DateCreated DESC 
	End

	Else If @Type = 'DMSDiscussionReply' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Reply' + @tdEnd +
								@tdBeg + 'Created By' + @tdEnd +
								@tdBeg + 'Date Created' + @tdEnd +
							'</tr></thead>'
		Select TOP 1 @retval += 
							'<tr>' + 
								@tdBeg + IsNull(CAST(ReplyMsg AS VARCHAR),'') + @tdEnd + 
								@tdBeg + IsNull(usr.FirstName,'') + ' ' + IsNull(usr.LastName,'') + @tdEnd + 
								@tdBegDate + Case When rep.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), rep.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd +
							'</tr>'
				From tblDMSDiscussionReply AS rep With(NoLock) 
				Inner Join tblDMSDiscussion AS disc With(NoLock) On rep.DiscussId = disc.DiscussId
				Left Join tblCPiUsers AS usr With(NoLock) On rep.UserId = usr.Id
				Where disc.DMSId = @Id Order By rep.DateCreated DESC
	End
	----------------------------------------------------------------------------------------------------
	--													T R A D E M A R K 
	----------------------------------------------------------------------------------------------------
	Else If @Type = 'TmkKWord'
		Select @retval += @Delim + Keyword
				From tblTmkKeyword kword WITH (NoLock)
				Where kword.TmkId = @Id Order By Keyword

	Else If @Type = 'TmkDesCtry'
		Select @retVal += @Delim + IsNull(DesCountry,'') + ' ' + IsNull(DesCaseType,'')
				From tblTmkDesignatedCountry desctry Where TmkId = @Id -- Order By DesignatedCountry, DesCaseType

	Else If @Type = 'TmkCost' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Invoice Date' + @tdEnd +
								@tdBeg + 'Invoice No.' + @tdEnd +
								@tdBeg + 'Amount' + @tdEnd +
								@tdBeg + 'Currency' + @tdEnd +
								@tdBeg + 'Payment Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBegDate + Case When InvoiceDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), InvoiceDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(InvoiceNumber,'') + @tdEnd + 
								@tdBegNum + Cast(IsNull(InvoiceAmount,0) * ISNULL(ExchangeRate, 1.0) as varchar(20)) + @tdEnd + 
								@tdBeg + IsNull(CurrencyType,'') + @tdEnd + 
								@tdBegDate + Case When PayDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), PayDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblTmkCostTracking cost With (NoLock)
				Where cost.TmkId = @Id Order By InvoiceDate
	End

	Else If @Type = 'TmkGoods' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Class' + @tdEnd +
								@tdBeg + 'Goods' + @tdEnd +
								@tdBeg + 'Standard?' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(stdgoods.Class,'') + ' ' + IsNull(stdgoods.ClassType,'') + @tdEnd + 
								'<td style="width: 500px; border:1px solid silver;">' +
									    + IsNull(class.Goods,'') + @tdEnd + 
								@tdBeg + 
										Case When class.IsStandardGoods <> 0 Then 'Yes' Else '' End + @tdEnd + 
							'</tr>'
				From tblTmkStandardGood stdgoods With (NoLock) Inner Join tblTmkTrademarkClass class With (NoLock) 
							On stdgoods.ClassId = class.ClassId
				Where class.TmkId = @Id
	End
	
	Else If @Type = 'TmkAssign' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'From' + @tdEnd +
								@tdBeg + 'To' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
								@tdBeg + 'Reel' + @tdEnd +
								@tdBeg + 'Frame' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(AssignmentFrom,'') + @tdEnd + 
								@tdBeg + IsNull(AssignmentTo,'') + @tdEnd + 
								@tdBegDate + Case When AssignmentDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), AssignmentDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Reel,'') + @tdEnd + 
								@tdBeg + IsNull(Frame,'') + @tdEnd + 
							'</tr>'
				From tblTmkAssignmentHistory assign With (NoLock)
				Where assign.TmkId = @Id Order By AssignmentDate
	End
	
	Else If @Type = 'TmkImage' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Image Title' + @tdEnd +
								@tdBeg + 'URL' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(doc.DocName,'') + @tdEnd + 
								@tdBeg + Case When doc.FileId IS NULL Then IsNull(DocUrl,'') ELSE '' END + @tdEnd + 
								@tdBegDate + Case When f.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), f.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
		From tblDocDocument doc WITH (NOLOCK) INNER JOIN
             tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId Where folder.DataKey = 'TmkId' and folder.DataKeyValue=@ID
	End

	--Else If @Type = 'TmkAction' Begin
	--	Set @header += 
	--						'<tr>' +
	--							@tdBeg + 'Action' + @tdEnd +
	--							@tdBeg + 'Due Date' + @tdEnd +
	--							@tdBeg + 'Indicator' + @tdEnd +
	--							@tdBeg + 'Date Taken' + @tdEnd +
	--							@tdBeg + 'Responsible' + @tdEnd +
	--						'</tr>'
	--	Select @retval += 
	--						'<tr>' + 
	--							@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
	--							@tdBeg + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
	--							@tdBeg + IsNull(Indicator,'') + @tdEnd + 
	--							@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
	--							@tdBeg + IsNull(act.Responsible,'') + @tdEnd + 
	--						'</tr>'
	--			From tblTmkActionDue AS act With(NoLock) Inner Join tblTmkDueDate AS due With(NoLock) ON act.ActId = due.ActId
	--			Where act.TmkId = @Id Order By due.DueDate
	--End
	
	Else If @Type = 'TmkActionAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBeg + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBegDate + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblTmkDueDate AS due With(NoLock) 
				INNER JOIN tblTmkActionDue AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.TmkId = @Id Order By due.DueDate
	End

	Else If @Type = 'ActionTmkAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBeg + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBegDate + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblTmkDueDate AS due With(NoLock) 
				INNER JOIN tblTmkActionDue AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'TmkOutstandingAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblTmkDueDate AS due With(NoLock)
				INNER JOIN tblTmkActionDue AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.TmkId = @Id 
					AND due.DateTaken IS NULL
				Order by due.DueDate
				--Where due.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'TmkNextAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				FROM dbo.tblTmkActionDue AS ad WITH (NOLOCK) INNER JOIN
                      dbo.tblTmkDueDate AS dd WITH (NOLOCK) ON ad.ActId = dd.ActId INNER JOIN
                          (SELECT     dbo.tbltmkActionDue.TmkId, MIN(dbo.tbltmkDueDate.DueDate) AS UpcomingDueDate
                            FROM          dbo.tbltmkActionDue WITH (NOLOCK) INNER JOIN
                                                   dbo.tbltmkDueDate ON dbo.tbltmkActionDue.ActId = dbo.tbltmkDueDate.ActId
                            WHERE      (dbo.tbltmkDueDate.DateTaken IS NULL) AND (dbo.tbltmkDueDate.Indicator <> 'reminder' AND 
                                                   dbo.tbltmkDueDate.DueDate >= (CONVERT(datetime, CONVERT(char(10), getdate(), 101))))
                            GROUP BY dbo.tbltmkActionDue.TmkId) tmpTmkUpcomingDueDate ON ad.TmkId = tmpTmkUpcomingDueDate.TmkId AND 
                      dd.DueDate = tmpTmkUpcomingDueDate.UpcomingDueDate
				WHERE (dd.DateTaken IS NULL) AND ad.TmkId = @Id
				Order by dd.DueDate
				--Where due.ActId = @Id Order By due.DueDate
	End
	
	Else If @Type = 'TmkConflict' Begin
		Set @header += 
							'<tr>' +
								@tdBeg + 'Direction' + @tdEnd +
								@tdBeg + 'Other Party' + @tdEnd +
								@tdBeg + 'Other Party Mark' + @tdEnd +
								@tdBeg + 'Status' + @tdEnd +
								@tdBeg + 'Application No.' + @tdEnd +
								@tdBeg + 'Registration No.' + @tdEnd +
							'</tr>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(Direction,'') + @tdEnd + 
								@tdBeg + IsNull(OtherParty,'') + @tdEnd + 
								@tdBeg + IsNull(OtherPartyMark,'') + @tdEnd + 
								@tdBeg + IsNull(ConflictStatus,'') + @tdEnd + 
								@tdBeg + IsNull(OPAppNumber,'') + @tdEnd + 
								@tdBeg + IsNull(OPRegNumber,'') + @tdEnd + 
							'</tr>'
				From tblTmkConflict AS conflict With(NoLock) 
				Where conflict.TmkId = @Id Order By conflict.OPAppNumber
	End
	----------------------------------------------------------------------------------------------------
	--												G E N E R A L   M A T T E R
	----------------------------------------------------------------------------------------------------
	Else If @Type = 'GMCtryCode'
		Select @retval += @Delim + Country
				From tblGMMatterCountry matctry WITH (NoLock)
				Where matctry.MatId = @Id Order By Country

	Else If @Type = 'GMCtryName'
		Select @retval += @Delim + CountryName
				From tblGMMatterCountry matctry WITH (NoLock) Inner Join tblGMCountry ctry With (NoLock) 
							On matctry.Country = ctry.Country
				Where matctry.MatId = @Id Order By CountryName

	--Else If @Type = 'GMAtty'
	--	Select @retval += @Delim + Attorney
	--			From tblGMMatterAttorney matatty WITH (NoLock)
	--			Where matatty.MatId = @Id Order By OrderOfEntry

	--Else If @Type = 'GMAttyName'
	--	Select @retval += @Delim + atty.AttorneyName
	--			From tblGMMatterAttorney matatty WITH (NoLock) Inner Join tblAttorney atty On matatty.Attorney = atty.Attorney
	--			Where matatty.MatId = @Id Order By OrderOfEntry

	
	If @Type = 'GMKWord'
		Select @retval += @Delim + Keyword
				From tblGMMatterKeyword kword WITH (NoLock)
				Where kword.MatId = @Id Order By Keyword
							
	Else If @Type = 'GMCost' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Invoice Date' + @tdEnd +
								@tdBeg + 'Invoice No.' + @tdEnd +
								@tdBeg + 'Amount' + @tdEnd +
								@tdBeg + 'Currency' + @tdEnd +
								@tdBeg + 'Payment Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBegDate + Case When InvoiceDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), InvoiceDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(InvoiceNumber,'') + @tdEnd + 
								@tdBegNum + Cast(IsNull(InvoiceAmount,0) * ISNULL(ExchangeRate, 1.0) as varchar(20)) + @tdEnd + 
								@tdBeg + IsNull(CurrencyType,'') + @tdEnd + 
								@tdBegDate + Case When PayDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), PayDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblGMCostTracking cost With (NoLock)
				Where cost.MatId = @Id Order By InvoiceDate
	End
	
	Else If @Type = 'GMOP' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Other Party' + @tdEnd +
								@tdBeg + 'Type' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(OtherParty,'') + @tdEnd + 
								@tdBeg + IsNull(OtherPartyType,'') + @tdEnd + 
							'</tr>'
				From tblGMMatterOtherParty AS op With(NoLock) 
				Where op.MatId = @Id Order By op.OtherParty
	End
	
	Else If @Type = 'GMOurPat' Begin
		Set @header += 
							
							'<thead><tr>' +
								@tdBeg + 'Case Number' + @tdEnd +
								@tdBeg + 'Country' + @tdEnd +
								@tdBeg + 'SubCase' + @tdEnd +
								@tdBeg + 'Patent' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' +
								@tdBeg + IsNull(CaseNumber,'') + @tdEnd + 
								@tdBeg + IsNull(Country,'') + @tdEnd + 
								@tdBeg + IsNull(SubCase,'') + @tdEnd + 
								'<td style="width: 500px; border:1px solid silver;">' +
										 + IsNull(Patent,'') + @tdEnd + 
							'</tr>'
				From tblGMMatterPatent AS op With(NoLock) 
				Where op.MatId = @Id Order By op.CaseNumber, op.Country, op.SubCase
	End
	
	Else If @Type = 'GMOPat' Begin
		Set @header += 
							'<thead><tr>' +
								'<td style="border:1px solid silver;" colspan="5">' +
									 + 'Patent' + @tdEnd +
								@tdBeg + 'Country' + @tdEnd +
							'</tr>' +
							'<tr>' +
								@tdBeg + 'Application No.' + @tdEnd +
								@tdBeg + 'Filing Date' + @tdEnd +
								@tdBeg + 'Publication No.' + @tdEnd +
								@tdBeg + 'Publication Date' + @tdEnd +
								@tdBeg + 'Patent No.' + @tdEnd +
								@tdBeg + 'Issue Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' +
								'<td style="border:1px solid silver;" colspan="5">' +
									 + IsNull(OtherPartyPatent,'') + @tdEnd +
								@tdBeg + IsNull(Country,'') + @tdEnd +
							'</tr>' +
							'<tr>' +
								@tdBeg + IsNull(AppNumber,'') + @tdEnd + 
								@tdBegDate + Case When FilDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), FilDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(PubNumber,'') + @tdEnd + 
								@tdBegDate + Case When PubDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), PubDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(PatNumber,'') + @tdEnd + 
								@tdBegDate + Case When IssDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), IssDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblGMMatterOtherPartyPatent AS op With(NoLock) 
				Where op.MatId = @Id Order By op.FilDate
	End
	
	Else If @Type = 'GMOurTmk' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Case Number' + @tdEnd +
								@tdBeg + 'Country' + @tdEnd +
								@tdBeg + 'SubCase' + @tdEnd +
								@tdBeg + 'Trademark' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' +
								@tdBeg + IsNull(CaseNumber,'') + @tdEnd + 
								@tdBeg + IsNull(Country,'') + @tdEnd + 
								@tdBeg + IsNull(SubCase,'') + @tdEnd + 
								'<td style="width: 500px; border:1px solid silver;">' +
											 + IsNull(Trademark,'') + @tdEnd + 
							'</tr>'
				From tblGMMatterTrademark AS op With(NoLock) 
				Where op.MatId = @Id Order By op.CaseNumber, op.Country, op.SubCase
	End
	
	Else If @Type = 'GMOTmk' Begin
		Set @header += 
							'<thead><tr>' +
								'<td style="border:1px solid silver;" colspan="5">' +
									 + 'Trademark' + @tdEnd +
								@tdBeg + 'Country' + @tdEnd +
							'</tr>' +
							'<tr>' +
								@tdBeg + 'Application No.' + @tdEnd +
								@tdBeg + 'Filing Date' + @tdEnd +
								@tdBeg + 'Publication No.' + @tdEnd +
								@tdBeg + 'Publication Date' + @tdEnd +
								@tdBeg + 'Registration No.' + @tdEnd +
								@tdBeg + 'Registration Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' +
								'<td style="border:1px solid silver;" colspan="5">' +
									 + IsNull(OtherPartyTrademark,'') + @tdEnd +
								@tdBeg + IsNull(Country,'') + @tdEnd +
							'</tr>' +
							'<tr>' +
								@tdBeg + IsNull(AppNumber,'') + @tdEnd + 
								@tdBegDate + Case When FilDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), FilDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(PubNumber,'') + @tdEnd + 
								@tdBegDate + Case When PubDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), PubDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(RegNumber,'') + @tdEnd + 
								@tdBegDate + Case When RegDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), RegDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblGMMatterOtherPartyTrademark AS op With(NoLock) 
				Where op.MatId = @Id Order By op.FilDate
	End
	--Else If @Type = 'GMAction' Begin
	--	Set @header += 
	--						'<tr>' +
	--							@tdBeg + 'Action' + @tdEnd +
	--							@tdBeg + 'Due Date' + @tdEnd +
	--							@tdBeg + 'Indicator' + @tdEnd +
	--							@tdBeg + 'Date Taken' + @tdEnd +
	--							@tdBeg + 'Responsible' + @tdEnd +
	--						'</tr>'
	--	Select @retval += 
	--						'<tr>' + 
	--							@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
	--							@tdBeg + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
	--							@tdBeg + IsNull(Indicator,'') + @tdEnd + 
	--							@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
	--							@tdBeg + IsNull(act.Responsible,'') + @tdEnd + 
	--						'</tr>'
	--			From tblGMActionDue AS act With(NoLock) Inner Join tblGMDueDate AS due With(NoLock) ON act.ActId = due.ActId
	--			Where act.MatId = @Id Order By due.DueDate
	--End
	
	Else If @Type = 'GMActionAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBeg + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBegDate + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblGMDueDate AS due With(NoLock) 
				INNER JOIN tblGMActionDue AS ad with(NoLock) ON due.ActId = ad.ActId
				Where ad.MatId = @Id Order By due.DueDate
	End

	Else If @Type = 'ActionGMAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBeg + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBegDate + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblGMDueDate AS due With(NoLock) 
				INNER JOIN tblGMActionDue AS ad with(NoLock) ON due.ActId = ad.ActId
				Where ad.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'GMOutstandingAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				From tblGMDueDate AS due With(NoLock)
				INNER JOIN tblGMActionDue AS ad With(NoLock) ON due.ActId = ad.ActId
				Where ad.MatId = @Id 
					AND due.DateTaken IS NULL
				Order by due.DueDate
				--Where due.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'GMNextAct' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Action' + @tdEnd +
								@tdBeg + 'Due Date' + @tdEnd +
								@tdBeg + 'Indicator' + @tdEnd +
								@tdBeg + 'Date Taken' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ActionDue,'') + @tdEnd + 
								@tdBegDate + Case When DueDate Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DueDate, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
								@tdBeg + IsNull(Indicator,'') + @tdEnd + 
								@tdBeg + Case When DateTaken Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), DateTaken, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
				FROM dbo.tblGMActionDue AS ad WITH (NOLOCK) INNER JOIN
                      dbo.tblGMDueDate AS dd WITH (NOLOCK) ON ad.ActId = dd.ActId INNER JOIN
                          (SELECT dbo.tblGMActionDue.MatId, MIN(dbo.tblGMDueDate.DueDate) AS UpcomingDueDate
                            FROM dbo.tblGMActionDue WITH (NOLOCK) INNER JOIN
                                                   dbo.tblGMDueDate ON dbo.tblGMActionDue.ActId = dbo.tblGMDueDate.ActId
                            WHERE (dbo.tblGMDueDate.DateTaken IS NULL) AND (dbo.tblGMDueDate.Indicator <> 'reminder' AND 
                                                   dbo.tblGMDueDate.DueDate >= (CONVERT(datetime, CONVERT(char(10), getdate(), 101))))
                            GROUP BY dbo.tblGMActionDue.MatId) tmpGMUpcomingDueDate ON ad.MatId = tmpGMUpcomingDueDate.MatId AND 
                      dd.DueDate = tmpGMUpcomingDueDate.UpcomingDueDate
				WHERE dd.DateTaken IS NULL AND ad.MatId = @Id
				Order by dd.DueDate
				--Where due.ActId = @Id Order By due.DueDate
	End

	Else If @Type = 'GMImage' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Image Title' + @tdEnd +
								@tdBeg + 'URL' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(doc.DocName,'') + @tdEnd + 
								@tdBeg + Case When doc.FileId IS NULL Then IsNull(DocUrl,'') ELSE '' END + @tdEnd + 
								@tdBegDate + Case When f.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), f.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
		From tblDocDocument doc WITH (NOLOCK) INNER JOIN
             tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId Where folder.DataKey = 'MatId' and folder.DataKeyValue=@ID
	End

		----------------------------------------------------------------------------------------------------	
	--								T R A D E M A R K   C L E A R A N CE
	----------------------------------------------------------------------------------------------------

	Else If @Type = 'TmcMarkInfo' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Questions' + @tdEnd +
								@tdBeg + 'Answers' + @tdEnd +								
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(guide.Question,'') + @tdEnd + 
								'<td style="width: 500px; border:1px solid silver;">' +
									    + Case When guide.AnswerType NOT LIKE 'DateTime' Then ISNULL(questions.Answer,'') 
											   When guide.AnswerType = 'DateTime' Then ISNULL(SUBSTRING(questions.Answer,0,CHARINDEX('T',questions.Answer)),'')  
											   Else '' End + @tdEnd + 						
							'</tr>'
				From tblTmcQuestion questions With (NoLock) 
					Inner Join tblTmcQuestionGuide guide With (NoLock) On questions.QuestionId = guide.QuestionId
					Inner Join tblTmcQuestionGroup grp With (NoLock) On guide.GroupId = grp.GroupId
				Where questions.TmcId = @Id AND grp.OrderOfEntry = 1
				Order by guide.OrderOfEntry
	End

	Else If @Type = 'TmcBrandInfo' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Questions' + @tdEnd +
								@tdBeg + 'Answers' + @tdEnd +								
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(guide.Question,'') + @tdEnd + 
								'<td style="width: 500px; border:1px solid silver;">' +
									    + Case When guide.AnswerType NOT LIKE 'DateTime' Then ISNULL(questions.Answer,'') 
											   When guide.AnswerType = 'DateTime' Then ISNULL(SUBSTRING(questions.Answer,0,CHARINDEX('T',questions.Answer)),'')  
											   Else '' End + @tdEnd + 						
							'</tr>'
				From tblTmcQuestion questions With (NoLock) 
					Inner Join tblTmcQuestionGuide guide With (NoLock) On questions.QuestionId = guide.QuestionId
					Inner Join tblTmcQuestionGroup grp With (NoLock) On guide.GroupId = grp.GroupId
				Where questions.TmcId = @Id AND grp.OrderOfEntry = 2
				Order by guide.OrderOfEntry
	End

	Else If @Type = 'TmcUsePlans' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Questions' + @tdEnd +
								@tdBeg + 'Answers' + @tdEnd +								
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(guide.Question,'') + @tdEnd + 
								'<td style="width: 500px; border:1px solid silver;">' +
									    + Case When guide.AnswerType NOT LIKE 'DateTime' Then ISNULL(questions.Answer,'') 
											   When guide.AnswerType = 'DateTime' Then ISNULL(SUBSTRING(questions.Answer,0,CHARINDEX('T',questions.Answer)),'')  
											   Else '' End + @tdEnd + 						
							'</tr>'
				From tblTmcQuestion questions With (NoLock) 
					Inner Join tblTmcQuestionGuide guide With (NoLock) On questions.QuestionId = guide.QuestionId
					Inner Join tblTmcQuestionGroup grp With (NoLock) On guide.GroupId = grp.GroupId
				Where questions.TmcId = @Id AND grp.OrderOfEntry = 3
				Order by guide.OrderOfEntry
	End

	Else If @Type = 'TmcArtwork' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Questions' + @tdEnd +
								@tdBeg + 'Answers' + @tdEnd +								
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(guide.Question,'') + @tdEnd + 
								'<td style="width: 500px; border:1px solid silver;">' +
									    + Case When guide.AnswerType NOT LIKE 'DateTime' Then ISNULL(questions.Answer,'') 
											   When guide.AnswerType = 'DateTime' Then ISNULL(SUBSTRING(questions.Answer,0,CHARINDEX('T',questions.Answer)),'')  
											   Else '' End + @tdEnd + 						
							'</tr>'
				From tblTmcQuestion questions With (NoLock) 
					Inner Join tblTmcQuestionGuide guide With (NoLock) On questions.QuestionId = guide.QuestionId
					Inner Join tblTmcQuestionGroup grp With (NoLock) On guide.GroupId = grp.GroupId
				Where questions.TmcId = @Id AND grp.OrderOfEntry = 4
				Order by guide.OrderOfEntry
	End

	Else If @Type = 'TmcGeneral' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Questions' + @tdEnd +
								@tdBeg + 'Answers' + @tdEnd +								
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(guide.Question,'') + @tdEnd + 
								'<td style="width: 500px; border:1px solid silver;">' +
									    + Case When guide.AnswerType NOT LIKE 'DateTime' Then ISNULL(questions.Answer,'') 
											   When guide.AnswerType = 'DateTime' Then ISNULL(SUBSTRING(questions.Answer,0,CHARINDEX('T',questions.Answer)),'')  
											   Else '' End + @tdEnd + 						
							'</tr>'
				From tblTmcQuestion questions With (NoLock) 
					Inner Join tblTmcQuestionGuide guide With (NoLock) On questions.QuestionId = guide.QuestionId
					Inner Join tblTmcQuestionGroup grp With (NoLock) On guide.GroupId = grp.GroupId
				Where questions.TmcId = @Id AND grp.OrderOfEntry = 5
				Order by guide.OrderOfEntry
	End

	Else If @Type = 'TmcKWord' Begin
		Select @retval += @Delim + Keyword
				From tblTmcKeyword kword WITH (NoLock)
				Where kword.TmcId = @Id Order By Keyword
	End
	
	Else If @Type = 'TmcImage' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Image Title' + @tdEnd +
								@tdBeg + 'URL' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(doc.DocName,'') + @tdEnd + 
								@tdBeg + Case When doc.FileId IS NULL Then IsNull(DocUrl,'') ELSE '' END + @tdEnd + 
								@tdBegDate + Case When f.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), f.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
		From tblDocDocument doc WITH (NOLOCK) INNER JOIN
             tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId Where folder.DataKey = 'TmcId' and folder.DataKeyValue=@ID
	End

	Else If @Type = 'TmcDiscussion' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Discussion' + @tdEnd +								
								@tdBeg + 'Created By' + @tdEnd +
								@tdBeg + 'Date Created' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(tmc.DiscussionMsg,'') + @tdEnd + 								
								@tdBeg + IsNull(usr.FirstName,'') + ' ' + IsNull(usr.LastName,'') + @tdEnd + 
								@tdBegDate + Case When tmc.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), tmc.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd +
							'</tr>'
				From tblTmcDiscussion AS tmc With(NoLock) 
				Left Join tblCPiUsers AS usr With(NoLock) On tmc.UserId = usr.Id
				Where tmc.TmcId = @Id Order By tmc.DiscussId
	End

	Else If @Type = 'TmcDiscussionReply' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Reply' + @tdEnd +
								@tdBeg + 'Created By' + @tdEnd +
								@tdBeg + 'Date Created' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ReplyMsg,'') + @tdEnd + 
								@tdBeg + IsNull(usr.FirstName,'') + ' ' + IsNull(usr.LastName,'') + @tdEnd + 
								@tdBegDate + Case When rep.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), rep.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd +
							'</tr>'
				From tblTmcDiscussionReply AS rep With(NoLock) 
				Inner Join tblTmcDiscussion AS tmc With(NoLock) On rep.DiscussId = tmc.DiscussId
				Left Join tblCPiUsers AS usr With(NoLock) On rep.UserId = usr.Id
				Where tmc.TmcId = @Id Order By rep.DateCreated
	End

	----------------------------------------------------------------------------------------------------	
	--								P A T E N T   C L E A R A N CE
	----------------------------------------------------------------------------------------------------

	If @Type = 'PacDiscussion' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Discussion' + @tdEnd +								
								@tdBeg + 'Created By' + @tdEnd +
								@tdBeg + 'Date Created' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(pac.DiscussionMsg,'') + @tdEnd + 								
								@tdBeg + IsNull(usr.FirstName,'') + ' ' + IsNull(usr.LastName,'') + @tdEnd + 
								@tdBegDate + Case When pac.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), pac.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd +
							'</tr>'
				From tblPacDiscussion AS pac With(NoLock) 
				Left Join tblCPiUsers AS usr With(NoLock) On pac.UserId = usr.Id
				Where pac.PacId = @Id Order By pac.DiscussId
	End

	Else If @Type = 'PacDiscussionReply' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Reply' + @tdEnd +
								@tdBeg + 'Created By' + @tdEnd +
								@tdBeg + 'Date Created' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(ReplyMsg,'') + @tdEnd + 
								@tdBeg + IsNull(usr.FirstName,'') + ' ' + IsNull(usr.LastName,'') + @tdEnd + 
								@tdBegDate + Case When rep.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), rep.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd +
							'</tr>'
				From tblPacDiscussionReply AS rep With(NoLock) 
				Inner Join tblPacDiscussion AS pac With(NoLock) On rep.DiscussId = pac.DiscussId
				Left Join tblCPiUsers AS usr With(NoLock) On rep.UserId = usr.Id
				Where pac.PacId = @Id Order By rep.DateCreated
	End
	Else If @Type = 'PacKWord' Begin
		Select @retval += @Delim + Keyword
				From tblPacKeyword kword WITH (NoLock)
				Where kword.PacId = @Id Order By Keyword
	End
	Else If @Type = 'PacInvtr' Begin
		Select @retval += @Delim + tblPatInventor.Inventor 
				From dbo.tblPatInventor  WITH (NoLock) Inner Join tblPacInventor invtr  WITH (NoLock) 
							ON tblPatInventor.InventorId = invtr.InventorId
				Where invtr.PacId = @Id 
				Order By invtr.OrderOfEntry
	End
	Else If @Type = 'PacImage' Begin
		Set @header += 
							'<thead><tr>' +
								@tdBeg + 'Image Title' + @tdEnd +
								@tdBeg + 'URL' + @tdEnd +
								@tdBeg + 'Date' + @tdEnd +
							'</tr></thead>'
		Select @retval += 
							'<tr>' + 
								@tdBeg + IsNull(doc.DocName,'') + @tdEnd + 
								@tdBeg + Case When doc.FileId IS NULL Then IsNull(DocUrl,'') ELSE '' END + @tdEnd + 
								@tdBegDate + Case When f.DateCreated Is Null Then '' Else Cast(replace(CONVERT(VARCHAR(11), f.DateCreated, 106), ' ', '-') As Varchar(12)) End + @tdEnd + 
							'</tr>'
		From tblDocDocument doc WITH (NOLOCK) INNER JOIN
             tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId Where folder.DataKey = 'PacId' and folder.DataKeyValue=@ID
	End

	----------------------------------------------------------------------------------------------------
	--															Clean up
	----------------------------------------------------------------------------------------------------
	-- clean up
	If @retval <> '' Begin
		If charindex(@tdEnd, @retval) > 0 
			Set @retval = @header + '<tbody>' + @retval + '</tbody>' + @footer
		Else
			Set @retval = substring(@retval, len(@delim)+1, len(@retval) - len(@Delim))
	End
	
	Return @retval

END

GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   FUNCTION [dbo].[fnSysGetFinalDate](@ActId int, @SysSrc varchar(2))
RETURNS DateTime AS
 
BEGIN
DECLARE @FinalDate as DateTime
 
IF @SysSrc = 'P'
       BEGIN
       SELECT @FinalDate = MAX(DD.DueDate)
       FROM         dbo.tblPatActionDue AD WITH(NOLOCK)
       INNER JOIN   dbo.tblPatDueDate  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
       WHERE AD.ActId = @ActId    
       AND (DD.DateTaken IS NULL)
       AND DD.Indicator NOT IN ('Reminder')
       GROUP BY AD.ActId
       END
ELSE IF @SysSrc = 'PI'
       BEGIN
       SELECT @FinalDate = MAX(DD.DueDate)
       FROM         dbo.tblPatActionDueInv AD WITH(NOLOCK)
       INNER JOIN   dbo.tblPatDueDateInv  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
       WHERE AD.ActId = @ActId    
       AND (DD.DateTaken IS NULL)
       AND DD.Indicator NOT IN ('Reminder')
       GROUP BY AD.ActId
       END

ELSE 
       IF @SysSrc = 'T'
              BEGIN
              SELECT @FinalDate = MAX(DD.DueDate)
              FROM         dbo.tblTmkActionDue AD WITH(NOLOCK)
              INNER JOIN   dbo.tblTmkDueDate  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
              WHERE AD.ActId = @ActId    
              AND (DD.DateTaken IS NULL)
              AND DD.Indicator NOT IN ('Reminder')
              GROUP BY AD.ActId
              END
       ELSE 
              IF @SysSrc = 'G'
                     BEGIN
                     SELECT @FinalDate = MAX(DD.DueDate)
                     FROM         dbo.tblGMActionDue AD WITH(NOLOCK)
                     INNER JOIN   dbo.tblGMDueDate  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
                     WHERE AD.ActId = @ActId    
                     AND (DD.DateTaken IS NULL)
                     AND DD.Indicator NOT IN ('Reminder')
                     GROUP BY AD.ActId
                     END
               ELSE IF @SysSrc = 'D'
                     BEGIN
                     SELECT @FinalDate = MAX(DD.DueDate)
                     FROM         dbo.tblDMSActionDue AD WITH(NOLOCK)
                     INNER JOIN   dbo.tblDMSDueDate  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
                     WHERE AD.ActId = @ActId    
                     AND (DD.DateTaken IS NULL)
                     AND DD.Indicator NOT IN ('Reminder')
                     GROUP BY AD.ActId
                     END
 
RETURN @FinalDate
END
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER View [dbo].[vwQE_Pat_ActionDueInv]
AS
SELECT     TOP (100) PERCENT actdue.InvId, ISNULL(actdue.ActId, 0) AS ActId, inv.CaseNumber, 
                      inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, 
					  actdue.ActionType, actdue.BaseDate, actdue.ResponseDate, 
                      actdue.VerifyDate, actdue.ComputerGenerated, actdue.IsElectronic, ra.Attorney AS Responsible, actdue.Remarks AS ActionRemarks, dbo.fnQEGetDetails('ActionPatActInv', 
                      actdue.ActId, '') AS DueDates, inv.RespOffice, actdue.CreatedBy, actdue.UpdatedBy, actdue.DateCreated, actdue.LastUpdate, 
					  dbo.fnSysGetFinalDate([actdue].[ActId], 'PI') As FinalDate,
 					  prio.Country as PriorityCountry,prio.AppNumber as PriorityNumber,prio.FilDate as PriorityDate,
					  CONVERT(nvarchar(50), 
                      DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday
FROM         dbo.tblPatActionDueInv AS actdue WITH (NOLOCK) INNER JOIN
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON actdue.InvId = inv.InvId LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS ra WITH (NOLOCK) ON actdue.ResponsibleID = ra.AttorneyID Outer Apply
					  (Select  Top 1 Country,AppNumber,FilDate From tblPatPriority prio WITH (NOLOCK) Where prio.InvId=inv.InvId Order by FilDate) prio

GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




CREATE OR ALTER    View [dbo].[vwQE_Pat_ActionDueDateInv]
AS
SELECT     TOP (100) PERCENT actdue.InvId, ISNULL(actdue.ActId, 0) AS ActId, inv.CaseNumber, 
                      inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3,
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, 
					  actdue.ActionType, actdue.BaseDate, actdue.ResponseDate, 
                      actdue.VerifyDate, actdue.ComputerGenerated, isnull(actdue.IsElectronic,0) as IsElectronic, ra.Attorney AS Responsible, actdue.Remarks AS ActionRemarks, 
					  dbo.fnSysGetFinalDate([actdue].[ActId], 'PI') As FinalDate,
					  inv.RespOffice, actdue.CreatedBy, actdue.UpdatedBy, actdue.DateCreated, actdue.LastUpdate, CONVERT(nvarchar(50), 
                      DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  actduedate.DDId, actduedate.ActionDue,actduedate.DueDate,actduedate.Indicator, actduedate.DateTaken,actduedate.Remarks as DueDateRemarks,
					  prio.Country as PriorityCountry,prio.AppNumber as PriorityNumber,prio.FilDate as PriorityDate,
					  actduedate.DateCreated as DueDateDateCreated,actduedate.LastUpdate as DueDateLastUpdate
FROM         dbo.tblPatActionDueInv AS actdue WITH (NOLOCK) INNER JOIN
             dbo.tblPatDueDateInv AS actduedate WITH (NOLOCK) ON actduedate.ActId = actdue.ActId  INNER JOIN
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON actdue.InvId = inv.InvId LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS ra WITH (NOLOCK) ON actdue.ResponsibleID = ra.AttorneyID Outer Apply
					  (Select  Top 1 Country,AppNumber,FilDate From tblPatPriority prio WITH (NOLOCK) Where prio.InvId=inv.InvId Order by FilDate) prio



GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO






CREATE OR ALTER     View [dbo].[vwQE_Pat_ActionDueDateInvDedocket]
AS
SELECT     TOP (100) PERCENT actdue.InvId, ISNULL(actdue.ActId, 0) AS ActId, inv.CaseNumber, 
                      inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3,
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, 
					  actdue.ActionType, actdue.BaseDate, actdue.ResponseDate, 
                      actdue.VerifyDate, actdue.ComputerGenerated, isnull(actdue.IsElectronic,0) as IsElectronic, ra.Attorney AS Responsible, actdue.Remarks AS ActionRemarks, 
					  inv.RespOffice, actdue.CreatedBy, actdue.UpdatedBy, actdue.DateCreated, actdue.LastUpdate, CONVERT(nvarchar(50), 
                      DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  actduedate.DDId, actduedate.ActionDue,actduedate.DueDate,actduedate.Indicator, actduedate.DateTaken,actduedate.Remarks as DueDateRemarks,
					  ddd.DeDocketId, Instruction,ddd.InstructedBy,ddd.Remarks as DedocketRemarks,
					  ddd.DateCreated as DeDocketDateCreated,actduedate.LastUpdate as  DeDocketLastUpdate
FROM         dbo.tblPatActionDueInv AS actdue WITH (NOLOCK) INNER JOIN
             dbo.tblPatDueDateInv AS actduedate WITH (NOLOCK) ON actduedate.ActId = actdue.ActId INNER JOIN  			 
			 dbo.tblPatDueDateInvDeDocket AS ddd WITH (NOLOCK) ON actduedate.DDId = ddd.DDId INNER JOIN  			 
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON inv.InvId = inv.InvId LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS ra WITH (NOLOCK) ON actdue.ResponsibleID = ra.AttorneyID

GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER           View [dbo].[vwQE_Pat_ActionDueDateInvDelegation]
AS
SELECT      actdue.InvId, ISNULL(actdue.ActId, 0) AS ActId, inv.CaseNumber, 
                      inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3,
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, 
					  actdue.ActionType, actdue.BaseDate, actdue.ResponseDate, 
                      actdue.VerifyDate, actdue.ComputerGenerated, isnull(actdue.IsElectronic,0) as IsElectronic, ra.Attorney AS Responsible, actdue.Remarks AS ActionRemarks, 
					  inv.RespOffice, actdue.CreatedBy, actdue.UpdatedBy, actdue.DateCreated, actdue.LastUpdate, CONVERT(nvarchar(50), 
                      DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  actduedate.DDId, actduedate.ActionDue,actduedate.DueDate,actduedate.Indicator, actduedate.DateTaken,actduedate.Remarks as DueDateRemarks,
					  ddd.DelegationId, ddd.GroupID, ddd.UserID, ddd.CreatedBy as AssignedBy,case when ddd.GroupID > 0 then grp.Description else isnull(u.FirstName,'') + ' ' + isnull(u.LastName,'')  end as AssignedTo

FROM       dbo.tblPatActionDueInv AS actdue WITH (NOLOCK) INNER JOIN
		   tblPatDueDateInv AS actduedate WITH (NOLOCK) ON actduedate.ActId = actdue.ActId INNER JOIN
			dbo.tblPatDueDateInvDelegation AS ddd WITH (NOLOCK) ON actduedate.DDId = ddd.DDId 
			 LEFT JOIN
			 dbo.tblCPiGroups AS grp WITH (NOLOCK) ON ddd.GroupId = grp.Id LEFT JOIN
			 dbo.tblCPIUsers AS u WITH (NOLOCK) ON ddd.UserId = u.Id 
			 INNER JOIN  			 		 
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON inv.InvId = inv.InvId LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS ra WITH (NOLOCK) ON actdue.ResponsibleID = ra.AttorneyID
	

GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO





CREATE OR ALTER             View [dbo].[vwQE_Pat_ActionDueDateInvDeletedDelegation]
AS
SELECT      actdue.InvId, ISNULL(actdue.ActId, 0) AS ActId, inv.CaseNumber, 
                      inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3,
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, 
					  actdue.ActionType, actdue.BaseDate, actdue.ResponseDate, 
                      actdue.VerifyDate, actdue.ComputerGenerated, isnull(actdue.IsElectronic,0) as IsElectronic, ra.Attorney AS Responsible, actdue.Remarks AS ActionRemarks, 
					  inv.RespOffice, actdue.CreatedBy, actdue.UpdatedBy, actdue.DateCreated, actdue.LastUpdate, CONVERT(nvarchar(50), 
                      DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  actduedate.DDId, actduedate.ActionDue,actduedate.DueDate,actduedate.Indicator, actduedate.DateTaken,actduedate.Remarks as DueDateRemarks,
					  ddd.DelegationId, ddd.GroupID, ddd.UserID, ddd.CreatedBy as AssignedBy,case when ddd.GroupID > 0 then grp.Description else isnull(u.FirstName,'') + ' ' + isnull(u.LastName,'')  end as AssignedTo

FROM         (
					  Select InvId, ActId,ActionType, BaseDate, ResponseDate,VerifyDate, ComputerGenerated, IsElectronic,Remarks,ResponsibleID, CreatedBy, UpdatedBy, DateCreated, LastUpdate From dbo.tblPatActionDueInv WITH (NOLOCK)
					  Union
					  Select actlog.InvId, DataKeyValue as ActId, actlog.ActionType, actlog.BaseDate, actlog.ResponseDate,actlog.VerifyDate, actlog.ComputerGenerated, actlog.IsElectronic,
					  actlog.Remarks,actLog.ResponsibleID, actlog.CreatedBy, actlog.UpdatedBy, actlog.DateCreated, actlog.LastUpdate
					  From tblDeleteLog d WITH (NOLOCK) cross apply openjson(d.record)
					  With(InvId int '$.InvId',
					  ActionType nvarchar(60) '$.ActionType',
					  BaseDate datetime2(7) '$.BaseDate',
					  ResponseDate datetime2(7) '$.ResponseDate',
					  VerifyDate datetime2(7) '$.VerifyDate',
					  ComputerGenerated bit '$.ComputerGenerated',
					  IsElectronic bit '$.IsElectronic',
					  Remarks nvarchar(max) '$.Remarks',
					  ResponsibleID int '$.ResponsibleID',
					  CreatedBy nvarchar(20) '$.CreatedBy',
					  UpdatedBy nvarchar(20) '$.UpdatedBy',
					  DateCreated datetime2(7) '$.DateCreated',
					  LastUpdate datetime2(7) '$.LastUpdate') as actlog
	                  Where SystemType='PI' and DataKey='ActId'
               ) AS actdue INNER JOIN
			 (
			 --Select ActId, DDId, ActionDue,DueDate,Indicator, DateTaken,Remarks From dbo.tblPatDueDate WITH (NOLOCK)
			 -- Union
			  Select dddLog.ActId, DataKeyValue as DDId, dddLog.ActionDue,dddLog.DueDate,dddLog.Indicator, dddLog.DateTaken,dddLog.Remarks From tblDeleteLog d WITH (NOLOCK) cross apply openjson(d.record)
					  With(ActId int '$.ActId',
					  ActionDue nvarchar(60) '$.ActionDue',
					  DueDate datetime2(7) '$.DueDate',
					  Indicator nvarchar(20) '$.Indicator',
					  DateTaken datetime2(7) '$.DateTaken',
					  Remarks nvarchar(max) '$.Remarks') as dddlog
	         Where SystemType='PI' and DataKey='DDId') AS actduedate
			 ON actduedate.ActId = actdue.ActId cross apply
			 ( Select DataKeyValue as DelegationId, dddLog.ActId,dddLog.DDId,dddLog.GroupId,dddLog.UserId,dddLog.CreatedBy    From tblDeleteLog d WITH (NOLOCK) cross apply openjson(d.record)
					  With(ActId int '$.ActId',
					  DDId int '$.DDId',
					  GroupId int '$.GroupId',
					  UserId nvarchar(450) '$.UserId',
					  CreatedBy nvarchar(20) '$.CreatedBy'
					  ) as dddlog
	         Where SystemType='PI' and DataKey='DelegationId' 
			 )
			 AS ddd  --ON actduedate.DDId = ddd.DDId 
			 LEFT JOIN
			 dbo.tblCPiGroups AS grp WITH (NOLOCK) ON ddd.GroupId = grp.Id LEFT JOIN
			 dbo.tblCPIUsers AS u WITH (NOLOCK) ON ddd.UserId = u.Id 
			 INNER JOIN  			 		 
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON actdue.InvId = inv.InvId LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS ra WITH (NOLOCK) ON actdue.ResponsibleID = ra.AttorneyID
					  where actduedate.DDId=ddd.DDId or actDueDate.ActId=ddd.ActId
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




create OR ALTER           View [dbo].[vwQE_Pat_ActionDueDateInvReassignedDelegation]
AS
SELECT      actdue.InvId, ISNULL(actdue.ActId, 0) AS ActId, inv.CaseNumber, 
                      inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3,
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, 
					  actdue.ActionType, actdue.BaseDate, actdue.ResponseDate, 
                      actdue.VerifyDate, actdue.ComputerGenerated, isnull(actdue.IsElectronic,0) as IsElectronic, ra.Attorney AS Responsible, actdue.Remarks AS ActionRemarks, 
					  inv.RespOffice, actdue.CreatedBy, actdue.UpdatedBy, actdue.DateCreated, actdue.LastUpdate, CONVERT(nvarchar(50), 
                      DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  actduedate.DDId, actduedate.ActionDue,actduedate.DueDate,actduedate.Indicator, actduedate.DateTaken,actduedate.Remarks as DueDateRemarks,
					  ddd.DelegationId, ddd.GroupID, ddd.UserID, ddd.CreatedBy as AssignedBy,case when ddd.GroupID > 0 then grp.Description else isnull(u.FirstName,'') + ' ' + isnull(u.LastName,'')  end as AssignedTo

FROM       dbo.tblPatActionDueInv AS actdue WITH (NOLOCK) INNER JOIN
		   tblPatDueDateInv AS actduedate WITH (NOLOCK) ON actduedate.ActId = actdue.ActId cross apply
			 ( Select DataKeyValue as DelegationId, dddLog.ActId,dddLog.DDId,dddLog.GroupId,dddLog.UserId,dddLog.CreatedBy    From tblDeleteLog d WITH (NOLOCK) cross apply openjson(d.record)
					  With(ActId int '$.ActId',
					  DDId int '$.DDId',
					  GroupId int '$.GroupId',
					  UserId nvarchar(450) '$.UserId',
					  CreatedBy nvarchar(20) '$.CreatedBy'
					  ) as dddlog
	         Where SystemType='PI' and DataKey='DelegationId' 
			 )
			 AS ddd  --ON actduedate.DDId = ddd.DDId 
			 LEFT JOIN
			 dbo.tblCPiGroups AS grp WITH (NOLOCK) ON ddd.GroupId = grp.Id LEFT JOIN
			 dbo.tblCPIUsers AS u WITH (NOLOCK) ON ddd.UserId = u.Id 
			 INNER JOIN  			 		 
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON actdue.InvId = inv.InvId LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS ra WITH (NOLOCK) ON actdue.ResponsibleID = ra.AttorneyID
					  where actduedate.DDId=ddd.DDId or actDueDate.ActId=ddd.ActId
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER view [dbo].[vwQE_Pat_ActionDueInvDeleted]
AS
SELECT     TOP (100) PERCENT actdue.InvId, ISNULL(actdue.ActId, 0) AS ActId, inv.CaseNumber, 
                      inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, inv.ClientRef, 
					  actdue.ActionType, actdue.BaseDate, actdue.ResponseDate, ra.Attorney as Responsible,
					  actdue.DeletedBy,actdue.DateDeleted,
					  CONVERT(nvarchar(50), DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday
FROM         (Select l.DataKeyValue as ActId, l.DeletedBy, l.DateDeleted, act.* from tblDeleteLog l cross apply openjson(l.record)
                  With(InvId int '$.InvId',
				  ResponsibleId int '$.ResponsibleId',
				  ActionType nvarchar(60) '$.ActionType',
				  BaseDate datetime2(7) '$.BaseDate',
				  ResponseDate datetime2(7) '$.ResponseDate') as act
               Where DataKey='ActId' and SystemType='PI') AS actdue  INNER JOIN
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON actdue.InvId = inv.InvId INNER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS ra WITH (NOLOCK) ON actdue.ResponsibleID = ra.AttorneyID

GO

CREATE OR ALTER    View [dbo].[vwQE_Pat_ActionInvImages]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as ActId, doc.DocId, inv.CaseNumber, 
                      inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, atty4.Attorney AS Attorney4,atty5.Attorney AS Attorney5,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, 
					  due.ActionType,due.BaseDate,
                      doc.DocName,f.DocFileName,f.ThumbFileName,f.DateCreated as ImageDate,doc.Remarks,f.UserFileName,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
			          dbo.tblPatActionDueInv due WITH (NOLOCK) on due.ActId=folder.DataKeyValue INNER JOIN
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON due.InvId = inv.InvId LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
				      dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
             Where folder.SystemType='PI' and folder.DataKey='ActId'   
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER      view [dbo].[vwPatImageActInv]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	    ,doc.[IncludeInWorkflow]
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='PI' and folder.DataKey='ActId'   


GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   VIEW [dbo].[_doc_root_pat_act_inv]
AS
SELECT        'ActId' AS DataKey, ad.ActId AS DataKeyValue, ad.CaseNumber + ' - ' + ad.ActionType + ' (' + REPLACE(CONVERT(varchar, ad.BaseDate, 106), ' ', '-') + ')' AS Text
FROM            dbo.tblPatActionDueInv AS ad WITH (NoLock) INNER JOIN
                         dbo.tblPatInvention AS inv WITH (NoLock) ON ad.InvId = inv.InvId
GO


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      VIEW [dbo].[_doc_root_pat_act_inv_docverification]
AS
SELECT        'InvId' AS DataKey, inv.InvId AS DataKeyValue, inv.CaseNumber,
						 ad.ActId as GroupId
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatActionDueInv AS ad WITH (NoLock) ON ad.InvId = inv.InvId
Where Exists(Select 1 From tblDocFolder folder WITH (NoLock) Inner Join tblDocDocument doc WITH (NoLock) On doc.FolderId=folder.FolderId 
Where folder.SystemType='PI' and folder.DataKey='InvId' and folder.DataKeyValue=inv.InvId)
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER    VIEW [dbo].[_doc_root_pat_act_inv_group]
AS
SELECT        'ActId' AS DataKey, ad.ActId AS DataKeyValue, ad.CaseNumber + ' - ' + ad.ActionType + ' (' + REPLACE(CONVERT(varchar, ad.BaseDate, 106), ' ', '-') + ')' AS Text,
						 inv.InvId as GroupId
FROM            dbo.tblPatActionDueInv AS ad WITH (NoLock) INNER JOIN
                         dbo.tblPatInvention AS inv WITH (NoLock) ON ad.InvId = inv.InvId
Where Exists(Select 1 From tblDocFolder folder WITH (NoLock) Inner Join tblDocDocument doc WITH (NoLock) On doc.FolderId=folder.FolderId 
Where folder.SystemType='PI' and folder.DataKey='ActId' and folder.DataKeyValue=ad.ActId)
GO


/* Yi 20240104 end */

/* jay 01/05/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-01-05'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 01/05/2024 end */